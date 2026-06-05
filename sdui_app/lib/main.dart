import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http; // Make sure 'http: ^1.1.0' is in pubspec.yaml

void main() {
  runApp(const SDUIMobileApp());
}

class SDUIMobileApp extends StatelessWidget {
  const SDUIMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SDUI Dynamic Client',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.grey[100],
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: true,
        ),
      ),
      home: const SDUIPageViewer(pageUrl: '/api/pages/home'),
    );
  }
}

/// =================================================================
/// 1. THE CORE ENGINE: A generic screen that renders ANY server URL
/// =================================================================
class SDUIPageViewer extends StatefulWidget {
  final String pageUrl;

  const SDUIPageViewer({super.key, required this.pageUrl});

  @override
  State<SDUIPageViewer> createState() => _SDUIPageViewerState();
}

class _SDUIPageViewerState extends State<SDUIPageViewer> {
  Map<String, dynamic>? _pageData;
  bool _isLoading = true;
  String _errorMessage = '';

  // Base URL for the Backend
  // Note: Use 'http://10.0.2.2:3000' for Android Emulators
  // Use 'http://localhost:3000' or 'http://127.0.0.1:3000' for iOS Simulators or Web
  final String baseUrl = 'http://10.0.2.2:3000';

  @override
  void initState() {
    super.initState();
    _fetchPageData();
  }

  Future<void> _fetchPageData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Connect to the actual Node.js Backend
      final uri = Uri.parse('$baseUrl${widget.pageUrl}');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _pageData = data;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = "Server Error: ${response.statusCode}";
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = "Failed to connect to backend: $e\nMake sure your Node.js server is running.";
        _isLoading = false;
      });
    }
  }

  /// CENTRAL ACTION HANDLER
  void _handleAction(String actionCode) {
    if (actionCode.startsWith('NAVIGATE_TO_')) {
      final route = actionCode.replaceAll('NAVIGATE_TO_', '');

      if (route == '/api/pages/home' || route == '/api/pages/profile') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => SDUIPageViewer(pageUrl: route)),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => SDUIPageViewer(pageUrl: route)),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action Executed: $actionCode')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_errorMessage.isNotEmpty) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 48),
                const SizedBox(height: 16),
                Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _fetchPageData, child: const Text("Retry"))
              ],
            ),
          ),
        ),
      );
    }

    final appBarData = _pageData!['appBar'];
    final List<dynamic> bodyWidgets = _pageData!['body'] ?? [];
    final bottomNavData = _pageData!['bottomNav'];

    return Scaffold(
      appBar: _buildAppBar(appBarData),
      body: ListView.builder(
        itemCount: bodyWidgets.length,
        itemBuilder: (context, index) {
          return SDUIParser.buildWidget(context, bodyWidgets[index], _handleAction);
        },
      ),
      bottomNavigationBar: _buildBottomNav(bottomNavData),
    );
  }

  /// Parses the AppBar JSON
  PreferredSizeWidget _buildAppBar(Map<String, dynamic> data) {
    Color bgColor = Colors.blue;
    if (data['backgroundColor'] != null) {
      String hex = data['backgroundColor'].toString().replaceAll('#', '0xFF');
      bgColor = Color(int.parse(hex));
    }

    List<Widget> actions = [];
    if (data['actions'] != null) {
      for (var act in data['actions']) {
        actions.add(IconButton(
          icon: Icon(_getIcon(act['icon'])),
          onPressed: () => _handleAction(act['action']),
        ));
      }
    }

    return AppBar(
      title: Text(data['title'] ?? ''),
      backgroundColor: bgColor,
      foregroundColor: Colors.white,
      automaticallyImplyLeading: data['showBackButton'] ?? false,
      actions: actions,
    );
  }

  /// Parses the Bottom Navigation JSON
  Widget? _buildBottomNav(Map<String, dynamic>? data) {
    if (data == null) return null;

    final items = data['items'] as List<dynamic>;

    return BottomNavigationBar(
      currentIndex: data['currentIndex'] ?? 0,
      selectedItemColor: const Color(0xFF232F3E),
      unselectedItemColor: Colors.grey,
      onTap: (index) => _handleAction(items[index]['action']),
      items: items.map((item) {
        return BottomNavigationBarItem(
          icon: Icon(_getIcon(item['icon'])),
          label: item['label'],
        );
      }).toList(),
    );
  }

  IconData _getIcon(String name) {
    switch (name) {
      case 'shopping_cart': return Icons.shopping_cart;
      case 'home': return Icons.home;
      case 'person': return Icons.person;
      default: return Icons.circle;
    }
  }
}

/// =================================================================
/// 2. THE SDUI PARSER: Maps JSON types to Native Flutter Widgets
/// =================================================================
class SDUIParser {
  static Widget buildWidget(BuildContext context, Map<String, dynamic> json, Function(String) onAction) {
    final type = json['type'];

    switch (type) {
      case 'HeroBanner':
        return GestureDetector(
          onTap: () => onAction(json['action']),
          child: Container(
            margin: const EdgeInsets.all(12.0),
            height: 180,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: DecorationImage(
                image: NetworkImage(json['imageUrl']),
                fit: BoxFit.cover,
              ),
            ),
          ),
        );

      case 'SectionHeader':
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Text(
            json['title'],
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        );

      case 'CategoryRow':
        final categories = json['categories'] as List<dynamic>;
        return SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            itemBuilder: (context, index) {
              final cat = categories[index];
              return _buildCategoryItem(cat['name'], cat['icon'], cat['action'], onAction);
            },
          ),
        );

      case 'ProductGrid':
        final products = json['products'] as List<dynamic>;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12.0),
          itemCount: products.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12.0,
            mainAxisSpacing: 12.0,
            childAspectRatio: 0.75,
          ),
          itemBuilder: (context, index) {
            return _buildProductCard(products[index], onAction);
          },
        );

      case 'CartItem':
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
          color: Colors.white,
          child: ListTile(
            leading:  Container(
              padding: EdgeInsets.all(8),
              color: Color(0xFFEEEEEE),
              child: Icon(Icons.inventory_2, color: Colors.grey),
            ),
            title: Text(json['title'], style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text("Qty: ${json['quantity']}"),
            trailing: Text(json['price'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        );

      case 'CheckoutButton':
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            onPressed: () => onAction(json['action']),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFD814), // Amazon Yellow
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(json['label'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        );

      case 'UserProfileHeader':
        return Container(
          padding: const EdgeInsets.all(24.0),
          color: const Color(0xFF232F3E),
          width: double.infinity,
          child: Column(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundImage: NetworkImage(json['avatarUrl']),
              ),
              const SizedBox(height: 12),
              Text(json['name'], style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold)),
              Text(json['email'], style: const TextStyle(color: Colors.white70)),
            ],
          ),
        );

      case 'MenuList':
        final items = json['items'] as List<dynamic>;
        return Container(
          color: Colors.white,
          child: Column(
            children: items.map((item) => ListTile(
              leading: Icon(_getIconData(item['icon'])),
              title: Text(item['label']),
              trailing: const Icon(Icons.chevron_right, size: 20),
              onTap: () => onAction(item['action']),
            )).toList(),
          ),
        );

      default:
        return Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(12),
          color: Colors.red[100],
          child: Text('Unsupported UI Component: $type', style: const TextStyle(color: Colors.red)),
        );
    }
  }

  // --- Helper Builders ---

  static Widget _buildCategoryItem(String name, String iconName, String action, Function(String) onAction) {
    return GestureDetector(
      onTap: () => onAction(action),
      child: Container(
        width: 85,
        margin: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white,
              child: Icon(_getIconData(iconName), color: const Color(0xFF232F3E)),
            ),
            const SizedBox(height: 8),
            Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  static Widget _buildProductCard(Map<String, dynamic> product, Function(String) onAction) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8.0)),
              child: Image.network(product['imageUrl'], width: double.infinity, fit: BoxFit.cover),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product['title'], maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(product['price'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFB12704))),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => onAction(product['action']),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD814),
                      foregroundColor: Colors.black,
                    ),
                    child: const Text("Add"),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  static IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'phone': return Icons.smartphone;
      case 'checkroom': return Icons.checkroom;
      case 'history': return Icons.history;
      case 'settings': return Icons.settings;
      case 'logout': return Icons.logout;
      default: return Icons.category;
    }
  }
}