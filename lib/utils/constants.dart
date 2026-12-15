/// App-wide constants for ViewArt
class AppConstants {
  AppConstants._();

  static const String appName = 'ViewArt';
  static const String appTagline = 'Where Art Finds Its Home';

  // --- Cloudinary ---
  // Replace with your actual Cloudinary credentials
  static const String cloudinaryCloudName = 'bsa2xrur';
  static const String cloudinaryUploadPreset = 'viewartapp';
  static const String cloudinaryBaseUrl =
    'https://api.cloudinary.com/v1_1/bsa2xrur/image/upload';

  // --- Firestore Collections ---
  static const String usersCollection = 'users';
  static const String artworksCollection = 'artworks';
  static const String artMaterialsCollection = 'art_materials';
  static const String cartCollection = 'cart';
  static const String favoritesCollection = 'favorites';
  static const String bidsCollection = 'bids';
  static const String notificationsCollection = 'notifications';
  static const String ordersCollection = 'orders';
  static const String transactionsCollection = 'transactions';

  // --- User Roles ---
  static const String roleAdmin = 'admin';
  static const String roleArtist = 'artist';
  static const String roleEnthusiast = 'enthusiast';

  // --- Order Statuses ---
  static const String orderPending = 'pending';
  static const String orderProcessing = 'processing';
  static const String orderShipped = 'shipped';
  static const String orderDelivered = 'delivered';
  static const String orderCancelled = 'cancelled';

  // --- Artwork Statuses ---
  static const String artworkPending = 'pending';
  static const String artworkApproved = 'approved';
  static const String artworkRejected = 'rejected';

  // --- Payment Methods ---
  static const List<String> paymentMethods = [
    'Credit Card',
    'Debit Card',
    'GCash',
    'Maya',
    'Cash on Delivery',
  ];

  // --- Platform Fee ---
  static const double platformFeeRate = 0.05;
  static const double shippingFeeRate = 0.05;

  // --- Art Categories ---
  static const List<String> artCategories = [
    'Painting',
    'Drawing',
    'Sculpture',
    'Photography',
    'Digital Art',
    'Mixed Media',
    'Printmaking',
    'Textile',
    'Ceramics',
    'Illustration',
    'Other',
  ];

  // --- Art Mediums ---
  static const List<String> artMediums = [
    'Oil on Canvas',
    'Watercolor',
    'Acrylic',
    'Charcoal',
    'Pencil',
    'Ink',
    'Pastel',
    'Digital',
    'Photography',
    'Mixed Media',
    'Other',
  ];

  // --- Material Categories ---
  static const List<String> materialCategories = [
    'Paints',
    'Brushes',
    'Canvas & Paper',
    'Pencils & Charcoal',
    'Inks & Pens',
    'Sculpting Tools',
    'Digital Tablets',
    'Frames & Mounts',
    'Other',
  ];
}
