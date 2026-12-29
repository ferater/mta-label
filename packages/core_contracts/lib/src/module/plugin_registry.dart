/// Generic Open-Closed plugin registry with fail-fast duplicate protection.
library;

/// Metadata descriptor for any pluggable module in MTA-Label.
class AppModuleDescriptor {
  const AppModuleDescriptor({
    required this.id,
    required this.displayName,
    required this.version,
    this.description = '',
  });

  final String id;
  final String displayName;
  final String version;
  final String description;
}

/// Typed, immutable-query registry enforcing OCP and DIP across compilers,
/// transports, data sources, and UI/server feature modules.
class PluginRegistry<T> {
  final Map<String, T> _items = <String, T>{};

  /// Registers [plugin] under canonical lowercase [id].
  /// Throws [StateError] if [id] is already registered (fail-fast).
  void register(String id, T plugin) {
    final normalized = id.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw ArgumentError.value(id, 'id', 'Plugin id cannot be empty');
    }
    if (_items.containsKey(normalized)) {
      throw StateError('Plugin "$normalized" is already registered');
    }
    _items[normalized] = plugin;
  }

  /// Looks up a plugin by [id], returning null if absent.
  T? find(String id) => _items[id.trim().toLowerCase()];

  /// Looks up a plugin by [id], throwing [StateError] if missing.
  T getRequired(String id) {
    final normalized = id.trim().toLowerCase();
    final found = _items[normalized];
    if (found == null) {
      throw StateError(
        'No plugin registered for "$normalized". '
        'Available: ${_items.keys.join(', ')}',
      );
    }
    return found;
  }

  /// Whether [id] is currently registered.
  bool contains(String id) => _items.containsKey(id.trim().toLowerCase());

  /// Immutable list of all registered IDs.
  List<String> get registeredIds => List<String>.unmodifiable(_items.keys);

  /// Immutable list of all registered plugin instances.
  List<T> get all => List<T>.unmodifiable(_items.values);
}
