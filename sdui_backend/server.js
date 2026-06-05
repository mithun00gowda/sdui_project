const express = require('express');
  const cors = require('cors');

  const app = express();
  const PORT = 3000;

  // Enable CORS so local Flutter web/emulators can access it
  app.use(cors());

  // ==========================================
  // SDUI PAGE ENDPOINTS
  // ==========================================

  // 1. HOME PAGE
  app.get('/api/pages/home', (req, res) => {
    res.json({
      // The server dictates the App Bar configuration
      appBar: {
        title: "SmartShop",
        backgroundColor: "#232F3E",
        actions: [
          { icon: "shopping_cart", action: "NAVIGATE_TO_/api/pages/cart" }
        ]
      },
      // The server dictates the main scrollable content
      body: [
        {
          type: "HeroBanner",
          imageUrl: "https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?q=80&w=2070",
          action: "NAVIGATE_TO_/api/pages/category"
        },
        {
          type: "HeroBanner",
          imageUrl: "https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?q=80&w=2070",
          action: "NAVIGATE_TO_/api/pages/category"
        },
        {
          type: "SectionHeader",
          title: "Trending Categories"
        },
        {
          type: "CategoryRow",
          categories: [
            { name: "Electronics", icon: "phone", action: "NAVIGATE_TO_/api/pages/category?id=elec" },
            { name: "Fashion", icon: "checkroom", action: "NAVIGATE_TO_/api/pages/category?id=fash" }
          ]
        }
      ],
      // The server dictates the Bottom Navigation Bar
      bottomNav: {
        currentIndex: 0,
        items: [
          { label: "Home", icon: "home", action: "NAVIGATE_TO_/api/pages/home" },
          { label: "Profile", icon: "person", action: "NAVIGATE_TO_/api/pages/profile" }
        ]
      }
    });
  });

  // 2. CATEGORY PAGE
  app.get('/api/pages/category', (req, res) => {
    const categoryId = req.query.id || 'all';
    let title = categoryId === 'elec' ? "Electronics" : categoryId === 'fash' ? "Fashion" : "All Products";

    res.json({
      appBar: {
        title: title,
        backgroundColor: "#232F3E",
        showBackButton: true // Instructs Flutter to show a back arrow
      },
      body: [
        {
          type: "ProductGrid",
          products: [
            { id: "1", title: "Wireless Mouse", price: "$29.99", imageUrl: "https://images.unsplash.com/photo-1527864550417-7fd91fc51a46?w=500", action: "ADD_TO_CART_1" },
            { id: "2", title: "Mechanical Keyboard", price: "$99.99", imageUrl: "https://images.unsplash.com/photo-1595225476474-87563907a212?w=500", action: "ADD_TO_CART_2" }
          ]
        }
      ],
      bottomNav: null // No bottom nav on sub-pages
    });
  });

  // 3. CART PAGE
  app.get('/api/pages/cart', (req, res) => {
    res.json({
      appBar: {
        title: "Your Cart",
        backgroundColor: "#232F3E",
        showBackButton: true
      },
      body: [
        {
          type: "SectionHeader",
          title: "Items (2)"
        },
        // Imagine a new component type "CartItem" that the Flutter app knows how to render
        {
          type: "CartItem",
          title: "Wireless Mouse",
          price: "$29.99",
          quantity: 1
        },
        {
          type: "CartItem",
          title: "Mechanical Keyboard",
          price: "$99.99",
          quantity: 1
        },
        {
          type: "CheckoutButton",
          label: "Proceed to Checkout - $129.98",
          action: "TRIGGER_PAYMENT_GATEWAY"
        }
      ],
      bottomNav: null
    });
  });

  // 4. PROFILE PAGE
  app.get('/api/pages/profile', (req, res) => {
    res.json({
      appBar: {
        title: "My Profile",
        backgroundColor: "#3e2b23",
        showBackButton: false
      },
      body: [
        {
          type: "UserProfileHeader",
          name: "John Doe",
          email: "john@example.com",
          avatarUrl: "https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=500"
        },
        {
          type: "MenuList",
          items: [
            { label: "Order History", icon: "history", action: "NAVIGATE_TO_/api/pages/orders" },
            {label: "Payment Methods", icon: "checkroom", action: "NAVIGATE_TO_/api/pages/payments" },
            { label: "Settings", icon: "settings", action: "OPEN_SETTINGS_MODAL" },
            { label: "Logout", icon: "logout", action: "LOGOUT_USER" }
          ]
        }
      ],
      bottomNav: {
        currentIndex: 1, // Highlights the second tab
        items: [
          { label: "Home", icon: "home", action: "NAVIGATE_TO_/api/pages/home" },
          { label: "Profile", icon: "person", action: "NAVIGATE_TO_/api/pages/profile" }
        ]
      }
    });
  });

  // Start the server
  app.listen(PORT, () => {
    console.log(`SDUI Backend is running on http://localhost:${PORT}`);
    console.log(`Try accessing: http://localhost:${PORT}/api/pages/home`);
  });