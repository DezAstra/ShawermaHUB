import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ============================================================
// НАСТРОЙКА API
// IP своего компьютера вместо localhost
// (например: 'http://192.168.1.100:8080')
// Для локального запуска Flutter: 'http://localhost:8080'
// Для Minikube: 'http://<minikube ip>:30080'
// ============================================================
const String kBaseUrl = 'http://10.0.2.2:8080';

void main() {
  runApp(const ShaurmaHubApp());
}

class ShaurmaHubApp extends StatelessWidget {
  const ShaurmaHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShaurmaHub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE65100)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

// ============================================================
// МОДЕЛЬ
// ============================================================

class Item {
  final int id;
  final String name;
  final String description;
  final double price;
  final String category;
  final String emoji;
  final bool available;

  Item({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.emoji,
    required this.available,
  });

  factory Item.fromJson(Map<String, dynamic> j) => Item(
    id: j['id'],
    name: j['name'],
    description: j['description'],
    price: (j['price'] as num).toDouble(),
    category: j['category'],
    emoji: j['emoji'],
    available: j['available'],
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'price': price,
    'category': category,
    'emoji': emoji,
    'available': available,
  };
}

// ============================================================
// API-СЕРВИС
// ============================================================

class ApiService {
  static const _base = kBaseUrl;

  static const _headers = {
    'Content-Type': 'application/json',
    'ngrok-skip-browser-warning': 'true',
  };

  static Future<List<Item>> getItems({String? category}) async {
    final uri = Uri.parse('$_base/items').replace(
        queryParameters: category != null ? {'category': category} : null);
    final res = await http.get(uri, headers: _headers);
    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((j) => Item.fromJson(j)).toList();
    }
    throw Exception('Ошибка загрузки: ${res.statusCode}');
  }

  static Future<Item> createItem(Map<String, dynamic> body) async {
    final res = await http.post(
      Uri.parse('$_base/items'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (res.statusCode == 201) return Item.fromJson(jsonDecode(res.body));
    throw Exception('Ошибка создания: ${res.statusCode}');
  }

  static Future<Item> updateItem(int id, Map<String, dynamic> body) async {
    final res = await http.put(
      Uri.parse('$_base/items/$id'),
      headers: _headers,
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) return Item.fromJson(jsonDecode(res.body));
    throw Exception('Ошибка обновления: ${res.statusCode}');
  }

  static Future<void> deleteItem(int id) async {
    final res = await http.delete(
      Uri.parse('$_base/items/$id'),
      headers: _headers,
    );
    if (res.statusCode != 200)
      throw Exception('Ошибка удаления: ${res.statusCode}');
  }
}
// ============================================================
// ГЛАВНЫЙ ЭКРАН
// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Item> _items = [];
  bool _loading = true;
  String? _error;
  String _selectedCategory = 'Все';
  final List<Map<String, String>> _categories = [
    {'name': 'Все', 'emoji': '🌯'},
    {'name': 'Шаурма', 'emoji': '🌯'},
    {'name': 'Напитки', 'emoji': '🥤'},
    {'name': 'Закуски', 'emoji': '🍟'},
  ];

  // Корзина: id → количество
  final Map<int, int> _cart = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ApiService.getItems(
        category: _selectedCategory == 'Все' ? null : _selectedCategory,
      );
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  int get _cartCount => _cart.values.fold(0, (s, v) => s + v);

  void _addToCart(Item item) {
    if (!item.available) return;
    setState(() => _cart[item.id] = (_cart[item.id] ?? 0) + 1);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.emoji} ${item.name} добавлен в корзину'),
        duration: const Duration(seconds: 1),
        backgroundColor: const Color(0xFFE65100),
      ),
    );
  }

  void _showItemSheet({Item? editItem}) {
    final nameCtrl = TextEditingController(text: editItem?.name ?? '');
    final descCtrl = TextEditingController(text: editItem?.description ?? '');
    final priceCtrl = TextEditingController(
        text: editItem != null ? editItem.price.toStringAsFixed(0) : '');
    String selectedCat = editItem?.category ?? 'Шаурма';
    String selectedEmoji = editItem?.emoji ?? '🌯';
    bool available = editItem?.available ?? true;

    final cats = ['Шаурма', 'Напитки', 'Закуски'];
    final emojis = ['🌯', '🥙', '🔥', '🥤', '🥛', '🍟', '🧅', '⭐'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSS) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(editItem != null ? Icons.edit : Icons.add_circle,
                      color: const Color(0xFFE65100)),
                  const SizedBox(width: 8),
                  Text(
                    editItem != null
                        ? 'Редактировать позицию'
                        : 'Новая позиция',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Выбор эмодзи
              Wrap(
                spacing: 8,
                children: emojis
                    .map((e) => GestureDetector(
                  onTap: () => setSS(() => selectedEmoji = e),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: selectedEmoji == e
                          ? const Color(0xFFE65100).withOpacity(0.2)
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      border: selectedEmoji == e
                          ? Border.all(color: const Color(0xFFE65100))
                          : null,
                    ),
                    child:
                    Text(e, style: const TextStyle(fontSize: 24)),
                  ),
                ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Название',
                  prefixIcon: Icon(Icons.fastfood),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Состав / описание',
                  prefixIcon: Icon(Icons.notes),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Цена (₽)',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: selectedCat,
                decoration: const InputDecoration(
                  labelText: 'Категория',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                ),
                items: cats
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setSS(() => selectedCat = v);
                },
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                title: const Text('В наличии'),
                value: available,
                onChanged: (v) => setSS(() => available = v),
                activeColor: const Color(0xFFE65100),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE65100)),
                onPressed: () async {
                  if (nameCtrl.text.isEmpty || priceCtrl.text.isEmpty) return;
                  final body = {
                    'name': nameCtrl.text,
                    'description': descCtrl.text,
                    'price': double.tryParse(priceCtrl.text) ?? 0,
                    'category': selectedCat,
                    'emoji': selectedEmoji,
                    'available': available,
                  };
                  try {
                    if (editItem != null) {
                      await ApiService.updateItem(editItem.id, body);
                    } else {
                      await ApiService.createItem(body);
                    }
                    Navigator.pop(ctx);
                    _load();
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Ошибка: $e')),
                    );
                  }
                },
                icon: const Icon(Icons.check),
                label: Text(editItem != null ? 'Сохранить' : 'Добавить'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteItem(Item item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить позицию?'),
        content: Text('«${item.name}» будет удалена из меню.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ApiService.deleteItem(item.id);
        _load();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text('🌯', style: TextStyle(fontSize: 24)),
            SizedBox(width: 8),
            Text('ShaurmaHub'),
          ],
        ),
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
        actions: [
          // Кнопка корзины
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CartScreen(cart: _cart, items: _items),
                  ),
                ),
              ),
              if (_cartCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.yellow,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$_cartCount',
                      style: const TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          // Фильтр категорий
          Container(
            color: const Color(0xFFBF360C).withOpacity(0.1),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((cat) {
                  final selected = _selectedCategory == cat['name'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${cat['emoji']} ${cat['name']}'),
                      selected: selected,
                      selectedColor: const Color(0xFFE65100),
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight: selected ? FontWeight.bold : null,
                      ),
                      onSelected: (_) {
                        setState(() => _selectedCategory = cat['name']!);
                        _load();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Контент
          Expanded(
            child: _loading
                ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFE65100)))
                : _error != null
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('😕', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(
                    'Нет соединения с сервером',
                    style: TextStyle(
                        fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Убедись, что backend запущен\n$kBaseUrl',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13, color: Colors.grey[500]),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE65100)),
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Повторить'),
                  ),
                ],
              ),
            )
                : _items.isEmpty
                ? const Center(
                child: Text('Позиций нет',
                    style: TextStyle(fontSize: 18)))
                : RefreshIndicator(
              onRefresh: _load,
              color: const Color(0xFFE65100),
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemCount: _items.length,
                itemBuilder: (_, i) => _ItemCard(
                  item: _items[i],
                  onAddToCart: () => _addToCart(_items[i]),
                  onEdit: () =>
                      _showItemSheet(editItem: _items[i]),
                  onDelete: () => _deleteItem(_items[i]),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
        onPressed: () => _showItemSheet(),
        icon: const Icon(Icons.add),
        label: const Text('Добавить'),
      ),
    );
  }
}

// ============================================================
// КАРТОЧКА ТОВАРА
// ============================================================

class _ItemCard extends StatelessWidget {
  final Item item;
  final VoidCallback onAddToCart;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ItemCard({
    required this.item,
    required this.onAddToCart,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Цветная шапка
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: item.available
                    ? [
                  const Color(0xFFE65100).withOpacity(0.8),
                  const Color(0xFFFF8A65).withOpacity(0.5),
                ]
                    : [
                  Colors.grey.withOpacity(0.5),
                  Colors.grey.withOpacity(0.3)
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item.emoji, style: const TextStyle(fontSize: 36)),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert,
                          color: Colors.white, size: 20),
                      onSelected: (v) {
                        if (v == 'edit') onEdit();
                        if (v == 'delete') onDelete();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'edit', child: Text('✏️  Редактировать')),
                        PopupMenuItem(
                            value: 'delete', child: Text('🗑️  Удалить')),
                      ],
                    ),
                  ],
                ),
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ],
            ),
          ),
          // Тело карточки
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${item.price.toInt()} ₽',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFFE65100)),
                      ),
                      if (!item.available)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('Нет',
                              style:
                              TextStyle(fontSize: 11, color: Colors.grey)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: item.available ? onAddToCart : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE65100),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('В корзину',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ЭКРАН КОРЗИНЫ
// ============================================================

class CartScreen extends StatefulWidget {
  final Map<int, int> cart;
  final List<Item> items;

  const CartScreen({super.key, required this.cart, required this.items});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late Map<int, int> _cart;

  @override
  void initState() {
    super.initState();
    _cart = Map.from(widget.cart);
  }

  List<Item> get _cartItems =>
      widget.items.where((i) => _cart.containsKey(i.id)).toList();

  double get _total =>
      _cartItems.fold(0, (s, i) => s + i.price * (_cart[i.id] ?? 0));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🛒 Корзина'),
        backgroundColor: const Color(0xFFE65100),
        foregroundColor: Colors.white,
      ),
      body: _cartItems.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🛒', style: TextStyle(fontSize: 64)),
            SizedBox(height: 12),
            Text('Корзина пуста',
                style: TextStyle(fontSize: 20, color: Colors.grey)),
          ],
        ),
      )
          : Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _cartItems.length,
              itemBuilder: (_, i) {
                final item = _cartItems[i];
                final qty = _cart[item.id] ?? 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Text(item.emoji,
                        style: const TextStyle(fontSize: 32)),
                    title: Text(item.name,
                        style:
                        const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${item.price.toInt()} ₽ × $qty'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          color: const Color(0xFFE65100),
                          onPressed: () {
                            setState(() {
                              if (qty <= 1) {
                                _cart.remove(item.id);
                              } else {
                                _cart[item.id] = qty - 1;
                              }
                            });
                          },
                        ),
                        Text('$qty',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          color: const Color(0xFFE65100),
                          onPressed: () =>
                              setState(() => _cart[item.id] = qty + 1),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, -2)),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Итого:',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    Text(
                      '${_total.toInt()} ₽',
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFE65100)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE65100),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      setState(() => _cart.clear());
                      widget.cart.clear();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Заказ оформлен! Ждите 🌯'),
                          backgroundColor: Color(0xFFE65100),
                        ),
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('Оформить заказ',
                        style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
