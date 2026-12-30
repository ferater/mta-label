import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:mta_api_contracts/mta_api_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_print_server/mta_print_server.dart';
import 'package:mta_server_db/mta_server_db.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:test/test.dart';

void main() {
  test('end-to-end REST API, Promote-to-Base, TCP 9100 print, and Print History', () async {
    // 1. Start mock TCP 9100 thermal printer
    final printerReceived = BytesBuilder();
    final mockPrinter = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(mockPrinter.close);
    final printerSub = mockPrinter.listen((socket) {
      socket.listen(printerReceived.add);
    });
    addTearDown(printerSub.cancel);

    // 2. Boot real MTA Print Server on random localhost port
    final db = MtaServerDatabase.inMemory();
    final app = MtaPrintServerApp.create(database: db);
    final httpServer = await shelf_io.serve(
      app.handler,
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(() async {
      await httpServer.close(force: true);
      await app.dispose();
    });

    final baseUrl = 'http://127.0.0.1:${httpServer.port}';

    // 3. Health check verifies all 4 compilers registered
    final health = await http.get(Uri.parse('$baseUrl/api/v1/health'));
    expect(health.statusCode, equals(200));
    final healthJson = jsonDecode(health.body) as Map<String, dynamic>;
    expect(
      healthJson['compilers'],
      containsAll(['zpl', 'tspl', 'easyplug', 'pdf']),
    );

    // 4. Create ALX 924 printer pointing to mock TCP 9100 socket
    final printerRes = await http.post(
      Uri.parse('$baseUrl/api/v1/printers'),
      body: jsonEncode(
        PrinterProfile.alx924Preset(
          id: 'alx-924',
          name: 'ALX 924 Hat 1',
          host: '127.0.0.1',
          port: mockPrinter.port,
        ).toJson(),
      ),
    );
    expect(printerRes.statusCode, equals(201));

    // 5. Create Base template assigned to ALX 924
    final now = DateTime.utc(2026, 12, 28);
    final baseRes = await http.post(
      Uri.parse('$baseUrl/api/v1/base-templates'),
      body: jsonEncode(
        BaseTemplate(
          id: 'base-koli',
          name: 'Koli 100x50',
          defaultPrinterId: 'alx-924',
          media: const MediaSpec(widthUm: 100000, heightUm: 50000),
          elements: const {
            'el-name': TextElement(
              id: 'el-name',
              name: 'Ürün',
              xUm: 5000,
              yUm: 5000,
              widthUm: 80000,
              heightUm: 10000,
              text: '{{urun}} #{{counter:serial}}',
            ),
          },
          elementOrder: const ['el-name'],
          createdAt: now,
          updatedAt: now,
        ).toJson(),
      ),
    );
    expect(baseRes.statusCode, equals(201));

    // 6. Create Product Variant with xUm override, then Promote-to-Base
    final varRes = await http.post(
      Uri.parse('$baseUrl/api/v1/variants'),
      body: jsonEncode(
        ProductVariant(
          id: 'var-a',
          baseTemplateId: 'base-koli',
          sku: 'SKU-A',
          name: 'Ürün A',
          fieldValues: const {'urun': 'TEST'},
          overrides: const {
            'el-name': {ElementPropertyKeys.xUm: 15000},
          },
          createdAt: now,
          updatedAt: now,
        ).toJson(),
      ),
    );
    expect(varRes.statusCode, equals(201));

    final promoteRes = await http.post(
      Uri.parse('$baseUrl/api/v1/variants/var-a/promote-to-base'),
      body: jsonEncode(
        const PromoteToBaseRequest(
          promoteAll: false,
          elementId: 'el-name',
          propertyKey: ElementPropertyKeys.xUm,
        ).toJson(),
      ),
    );
    expect(promoteRes.statusCode, equals(200));
    final promoted = jsonDecode(promoteRes.body) as Map<String, dynamic>;
    expect(promoted['promotedPropertyCount'], equals(1));

    // 7. Print 2 copies over mock TCP 9100 (atomic counters 00001..00002)
    final printRes = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        const CreatePrintJobRequest(
          baseTemplateId: 'base-koli',
          variantId: 'var-a',
          copies: 2,
        ).toJson(),
      ),
    );
    expect(printRes.statusCode, equals(201));
    final jobJson = jsonDecode(printRes.body) as Map<String, dynamic>;
    expect(jobJson['status'], equals('completed'));
    expect(jobJson['counterRangeUsed'], equals('serial:00001..00002'));

    // Verify Easy Plug output actually arrived on mock TCP 9100 socket with promoted x=15.00 mm!
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final wireText = utf8.decode(printerReceived.takeBytes(), allowMalformed: true);
    expect(wireText, contains('#!A1'));
    expect(wireText, contains('#T15.00'));
    expect(wireText, contains('TEST ##00001'));
    expect(wireText, contains('TEST ##00002'));

    // 8. Verify Print History log
    final historyRes = await http.get(Uri.parse('$baseUrl/api/v1/print-jobs'));
    expect(historyRes.statusCode, equals(200));
    final historyItems = (jsonDecode(historyRes.body)['items'] as List);
    expect(historyItems.length, equals(1));
  });

  test('counter startValue, non-printable omission, failed print rollback, and persist toggle', () async {
    final received = BytesBuilder();
    final mockPrinter = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(mockPrinter.close);
    final sub = mockPrinter.listen((s) => s.listen(received.add));
    addTearDown(sub.cancel);

    final db = MtaServerDatabase.inMemory();
    final app = MtaPrintServerApp.create(database: db);
    final httpServer = await shelf_io.serve(
      app.handler,
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(() async {
      await httpServer.close(force: true);
      await app.dispose();
    });

    final baseUrl = 'http://127.0.0.1:${httpServer.port}';
    final now = DateTime.utc(2026, 12, 29);

    // Working printer + unreachable printer (closed port)
    await http.post(
      Uri.parse('$baseUrl/api/v1/printers'),
      body: jsonEncode(
        PrinterProfile.gainschaGa2408tPreset(
          id: 'p-ok',
          name: 'OK Printer',
          host: '127.0.0.1',
          port: mockPrinter.port,
        ).toJson(),
      ),
    );
    final closedSock = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final deadPort = closedSock.port;
    await closedSock.close();
    await http.post(
      Uri.parse('$baseUrl/api/v1/printers'),
      body: jsonEncode(
        PrinterProfile.gainschaGa2408tPreset(
          id: 'p-dead',
          name: 'Dead Printer',
          host: '127.0.0.1',
          port: deadPort,
        ).toJson(),
      ),
    );

    // Base template with counter startValue=100, step=2, padWidth=4, prefix='SN-'
    // and one non-printable reference text element.
    await http.post(
      Uri.parse('$baseUrl/api/v1/base-templates'),
      body: jsonEncode(
        BaseTemplate(
          id: 'base-cnt',
          name: 'Sayaç Testi',
          defaultPrinterId: 'p-ok',
          media: const MediaSpec(widthUm: 80000, heightUm: 80000),
          elements: const {
            'el-ser': TextElement(
              id: 'el-ser',
              name: 'Seri',
              xUm: 5000,
              yUm: 5000,
              widthUm: 60000,
              heightUm: 8000,
              text: 'NO {{counter:serial}}',
              promptAtPrint: true,
            ),
            'el-noprint': TextElement(
              id: 'el-noprint',
              name: 'Kılavuz',
              xUm: 5000,
              yUm: 20000,
              widthUm: 60000,
              heightUm: 8000,
              text: 'DO_NOT_PRINT_ME',
              printable: false,
            ),
          },
          elementOrder: const ['el-ser', 'el-noprint'],
          counterDefaults: const {
            'serial': CounterConfig(
              startValue: 100,
              step: 2,
              padWidth: 4,
              prefix: 'SN-',
            ),
          },
          createdAt: now,
          updatedAt: now,
        ).toJson(),
      ),
    );

    // 1. Print to DEAD printer -> MUST fail and MUST NOT advance DB counter!
    final failRes = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        const CreatePrintJobRequest(
          baseTemplateId: 'base-cnt',
          runtimePrinterIdOverride: 'p-dead',
          copies: 3,
        ).toJson(),
      ),
    );
    expect(failRes.statusCode, equals(201));
    expect(jsonDecode(failRes.body)['status'], equals('failed'));

    final countersAfterFail =
        (jsonDecode((await http.get(Uri.parse('$baseUrl/api/v1/counters'))).body)['items'] as List);
    expect(countersAfterFail, isEmpty);

    // 2. Print 2 copies to OK printer -> starts cleanly at startValue=100 -> SN-0100, SN-0102
    final ok1 = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        const CreatePrintJobRequest(
          baseTemplateId: 'base-cnt',
          copies: 2,
        ).toJson(),
      ),
    );
    final ok1Json = jsonDecode(ok1.body) as Map<String, dynamic>;
    expect(ok1Json['status'], equals('completed'));
    expect(ok1Json['counterRangeUsed'], equals('serial:SN-0100..SN-0102'));

    await Future<void>.delayed(const Duration(milliseconds: 60));
    final wire1 = utf8.decode(received.takeBytes(), allowMalformed: true);
    expect(wire1, contains('NO SN-0100'));
    expect(wire1, contains('NO SN-0102'));
    expect(wire1, isNot(contains('DO_NOT_PRINT_ME')));

    // 3. One-off start override (persistCounterOverrides=false) -> prints SN-0500 without changing DB counter (102)
    final oneOff = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        const CreatePrintJobRequest(
          baseTemplateId: 'base-cnt',
          copies: 1,
          counterStartOverrides: {'serial': 500},
          persistCounterOverrides: false,
        ).toJson(),
      ),
    );
    expect(jsonDecode(oneOff.body)['counterRangeUsed'], equals('serial:SN-0500'));

    // Next normal print continues from 102 + 2 = 104!
    final nextNormal = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        const CreatePrintJobRequest(
          baseTemplateId: 'base-cnt',
          copies: 1,
        ).toJson(),
      ),
    );
    expect(jsonDecode(nextNormal.body)['counterRangeUsed'], equals('serial:SN-0104'));

    // 4. Persistent start override (persistCounterOverrides=true) -> prints SN-0200..SN-0202 and next continues at SN-0204!
    final persistOverride = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        const CreatePrintJobRequest(
          baseTemplateId: 'base-cnt',
          copies: 2,
          counterStartOverrides: {'serial': 200},
          persistCounterOverrides: true,
        ).toJson(),
      ),
    );
    expect(
      jsonDecode(persistOverride.body)['counterRangeUsed'],
      equals('serial:SN-0200..SN-0202'),
    );

    final afterPersist = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        const CreatePrintJobRequest(
          baseTemplateId: 'base-cnt',
          copies: 1,
        ).toJson(),
      ),
    );
    expect(jsonDecode(afterPersist.body)['counterRangeUsed'], equals('serial:SN-0204'));

    // 5. Unsaved draft snapshot print -> prints modified text WITHOUT mutating DB BaseTemplate!
    received.clear();
    final draftBase = BaseTemplate(
      id: 'base-cnt',
      name: 'Sayaç Testi',
      defaultPrinterId: 'p-ok',
      media: const MediaSpec(widthUm: 80000, heightUm: 80000),
      elements: const {
        'el-draft': TextElement(
          id: 'el-draft',
          name: 'Taslak',
          xUm: 5000,
          yUm: 5000,
          widthUm: 60000,
          heightUm: 8000,
          text: 'UNSAVED_DRAFT_PREVIEW',
        ),
        'el-dm': BarcodeElement(
          id: 'el-dm',
          name: 'DM',
          xUm: 10000,
          yUm: 20000,
          widthUm: 20000,
          heightUm: 20000,
          symbology: BarcodeSymbology.dataMatrix,
          data: 'DM-001',
        ),
      },
      elementOrder: const ['el-draft', 'el-dm'],
      createdAt: now,
      updatedAt: now,
    );
    final draftRes = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        CreatePrintJobRequest(
          baseTemplateId: 'base-cnt',
          baseTemplateSnapshot: draftBase,
          copies: 1,
        ).toJson(),
      ),
    );
    expect(draftRes.statusCode, equals(201));
    expect(jsonDecode(draftRes.body)['status'], equals('completed'));

    await Future<void>.delayed(const Duration(milliseconds: 60));
    final draftWire = utf8.decode(received.takeBytes(), allowMalformed: true);
    expect(draftWire, contains('UNSAVED_DRAFT_PREVIEW'));
    // 20x20mm DataMatrix at 203 DPI -> auto-scaled x11 (not tiny x2/x5!)
    expect(draftWire, contains(',x11,"DM-001"'));

    // DB template still has original 'el-ser' element, NOT 'UNSAVED_DRAFT_PREVIEW'
    final savedBaseRes = await http.get(
      Uri.parse('$baseUrl/api/v1/base-templates/base-cnt'),
    );
    expect(savedBaseRes.body, isNot(contains('UNSAVED_DRAFT_PREVIEW')));
    expect(savedBaseRes.body, contains('el-ser'));

    // 6. Reprint with sameNumber -> reprints original SN-0100..SN-0102 WITHOUT advancing DB counter (currently 204)!
    received.clear();
    final originalJobId = ok1Json['id'] as String;
    final reprintSameRes = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs/$originalJobId/reprint'),
      body: jsonEncode(
        const ReprintJobRequest(
          counterMode: ReprintCounterMode.sameNumber,
        ).toJson(),
      ),
    );
    expect(reprintSameRes.statusCode, equals(201));
    final reprintSameJson =
        jsonDecode(reprintSameRes.body) as Map<String, dynamic>;
    expect(reprintSameJson['status'], equals('completed'));
    expect(
      reprintSameJson['counterRangeUsed'],
      equals('serial:SN-0100..SN-0102'),
    );

    // 7. Reprint with nextNumber -> allocates next sequential range (SN-0206..SN-0208) AND advances DB counter!
    final reprintNextRes = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs/$originalJobId/reprint'),
      body: jsonEncode(
        const ReprintJobRequest(
          counterMode: ReprintCounterMode.nextNumber,
        ).toJson(),
      ),
    );
    expect(reprintNextRes.statusCode, equals(201));
    final reprintNextJson =
        jsonDecode(reprintNextRes.body) as Map<String, dynamic>;
    expect(reprintNextJson['status'], equals('completed'));
    expect(
      reprintNextJson['counterRangeUsed'],
      equals('serial:SN-0206..SN-0208'),
    );

    // Subsequent normal print continues from 208 + 2 = 210!
    final afterReprintNext = await http.post(
      Uri.parse('$baseUrl/api/v1/print-jobs'),
      body: jsonEncode(
        const CreatePrintJobRequest(
          baseTemplateId: 'base-cnt',
          copies: 1,
        ).toJson(),
      ),
    );
    expect(
      jsonDecode(afterReprintNext.body)['counterRangeUsed'],
      equals('serial:SN-0210'),
    );

    // 8. BaseTemplate historyVisibleFields persistence + computed field snapshot & nextNumber recompute
    await http.post(
      Uri.parse('$baseUrl/api/v1/base-templates'),
      body: jsonEncode(
        BaseTemplate(
          id: 'base-hist',
          name: 'Palet Geçmiş',
          defaultPrinterId: 'p-ok',
          media: const MediaSpec(widthUm: 80000, heightUm: 80000),
          elements: const {
            'el-lot': TextElement(
              id: 'el-lot',
              name: 'Lot',
              xUm: 5000,
              yUm: 5000,
              widthUm: 60000,
              heightUm: 8000,
              text: 'LOT {{lot_no}}',
            ),
          },
          elementOrder: const ['el-lot'],
          defaultFieldValues: const {'kod': 'RM035'},
          counterDefaults: const {
            'sira': CounterConfig(startValue: 1, step: 1, padWidth: 2),
          },
          computedFields: {
            'lot_no': ComputedFieldDefinition(
              key: 'lot_no',
              parts: const [
                ComputedFieldPart(
                  source: ComputedPartSource.variable,
                  value: 'kod',
                  transform: ComputedPartTransform.right,
                  paramInt: 3,
                ),
                ComputedFieldPart(
                  source: ComputedPartSource.counter,
                  value: 'sira',
                ),
              ],
            ),
          },
          historyVisibleFields: const ['lot_no', 'kod'],
          createdAt: now,
          updatedAt: now,
        ).toJson(),
      ),
    );

    final loadedHistBase = jsonDecode(
      (await http.get(Uri.parse('$baseUrl/api/v1/base-templates/base-hist'))).body,
    ) as Map<String, dynamic>;
    expect(loadedHistBase['historyVisibleFields'], equals(['lot_no', 'kod']));

    final histJob1 = jsonDecode(
      (await http.post(
        Uri.parse('$baseUrl/api/v1/print-jobs'),
        body: jsonEncode(
          const CreatePrintJobRequest(
            baseTemplateId: 'base-hist',
            copies: 1,
          ).toJson(),
        ),
      )).body,
    ) as Map<String, dynamic>;
    expect(histJob1['resolvedDataSnapshot']['lot_no'], equals('03501'));

    // Reprint with nextNumber -> counter advances to 02 AND computed lot_no recomputes to 03502!
    final histReprintNext = jsonDecode(
      (await http.post(
        Uri.parse('$baseUrl/api/v1/print-jobs/${histJob1['id']}/reprint'),
        body: jsonEncode(
          const ReprintJobRequest(
            counterMode: ReprintCounterMode.nextNumber,
          ).toJson(),
        ),
      )).body,
    ) as Map<String, dynamic>;
    expect(histReprintNext['counterRangeUsed'], equals('sira:02'));
    expect(histReprintNext['resolvedDataSnapshot']['lot_no'], equals('03502'));
  });
}
