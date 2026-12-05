part of 'studio_models.dart';

const studioSteps = <String>[
  'Identity & audience',
  'Screens & features',
  'Theme',
  'Logo & brand assets',
  'Components & navigation',
  'Connections & interactions',
  'AI UI Design workspace',
  'Review & export',
];

const categories = <String>[
  'Education',
  'E-commerce',
  'Healthcare',
  'Food & Beverage',
  'Finance',
  'Travel & Tourism',
  'Productivity',
  'Social & Community',
  'Business / SaaS',
  'Events',
  'Other',
];

const suggestions = <String, List<String>>{
  'Education': [
    'Welcome',
    'Sign in',
    'Student dashboard',
    'Courses',
    'Course details',
    'Assignments',
    'Progress',
    'Profile',
  ],
  'E-commerce': [
    'Home',
    'Sign in',
    'Product catalog',
    'Product details',
    'Cart',
    'Checkout',
    'Orders',
    'Profile',
  ],
  'Healthcare': [
    'Welcome',
    'Sign in',
    'Dashboard',
    'Find a doctor',
    'Doctor details',
    'Appointments',
    'Medical records',
    'Profile',
  ],
  'Food & Beverage': [
    'Home',
    'Sign in',
    'Menu',
    'Item details',
    'Basket',
    'Checkout',
    'Track order',
    'Profile',
  ],
  'Finance': [
    'Welcome',
    'Sign in',
    'Overview',
    'Transactions',
    'Transfer',
    'Cards',
    'Reports',
    'Profile',
  ],
  'Travel & Tourism': [
    'Explore',
    'Sign in',
    'Destinations',
    'Trip details',
    'Itinerary',
    'Bookings',
    'Saved places',
    'Profile',
  ],
  'Productivity': [
    'Today',
    'Sign in',
    'Dashboard',
    'Projects',
    'Task details',
    'Calendar',
    'Activity',
    'Profile',
  ],
  'Social & Community': [
    'Feed',
    'Sign in',
    'Discover',
    'Post details',
    'Messages',
    'Notifications',
    'Community',
    'Profile',
  ],
  'Business / SaaS': [
    'Dashboard',
    'Sign in',
    'Workspace',
    'Projects',
    'Analytics',
    'Team',
    'Billing',
    'Settings',
  ],
  'Events': [
    'Discover',
    'Sign in',
    'Event list',
    'Event details',
    'Tickets',
    'My bookings',
    'Schedule',
    'Profile',
  ],
  'Other': [
    'Welcome',
    'Sign in',
    'Dashboard',
    'Explore',
    'Details',
    'Activity',
    'Settings',
  ],
};

List<String> suggestFeatures(String category, String screen) {
  final label = screen.toLowerCase();
  if (label.contains('sign in') || label.contains('login')) {
    return [
      'Email field',
      'Password field',
      'Sign in button',
      'Forgot password link',
      'Validation messages',
    ];
  }
  if (label.contains('checkout')) {
    return [
      'Order summary',
      'Address form',
      'Payment method selection',
      'Confirm button',
      'Error state',
    ];
  }
  if (label.contains('profile') || label.contains('settings')) {
    return [
      'Profile details',
      'Edit action',
      'Preferences',
      'Save changes',
      'Success message',
    ];
  }
  if (label.contains('dashboard') || label.contains('overview')) {
    return [
      'Header',
      'Summary cards',
      'Quick actions',
      'Recent activity',
      'Empty state',
    ];
  }
  if (label.contains('details')) {
    return [
      'Hero image',
      'Title & description',
      'Information cards',
      'Primary action',
      'Related items',
    ];
  }
  if (label.contains('catalog') ||
      label.contains('list') ||
      label.contains('menu') ||
      label.contains('explore')) {
    return [
      'Search bar',
      'Filter chips',
      'Category tabs',
      'Item cards',
      'Empty results state',
    ];
  }
  if (label.contains('cart') || label.contains('basket')) {
    return [
      'Cart items',
      'Quantity controls',
      'Price summary',
      'Remove action',
      'Continue button',
    ];
  }
  return [
    'Header',
    'Search bar',
    'Content cards',
    'Primary button',
    'Empty state',
  ];
}

const packNames = <String>[
  'Aurora',
  'Minimal',
  'Glass',
  'Neo Brutal',
  'Soft',
  'Editorial',
  'Corporate',
  'Pastel',
  'Midnight',
  'Outline',
  'Gradient',
  'Bento',
];

const componentKinds = <String>[
  'Button',
  'Card',
  'Image',
  'Input',
  'Search',
  'Dropdown',
  'Tabs',
  'Navigation',
  'Modal',
  'Checkbox',
  'Toggle',
  'Chip',
  'Table',
  'Chart',
  'Avatar',
  'Toast',
];

const presetPalettes = <String, List<int>>{
  'Violet Bloom': [0xFF7661ED, 0xFFB8A7FF, 0xFFF7F5FF],
  'Ocean Blue': [0xFF2563EB, 0xFF60A5FA, 0xFFF0F7FF],
  'Emerald Mint': [0xFF059669, 0xFF5EEAD4, 0xFFF0FDF8],
  'Rose Quartz': [0xFFDB2777, 0xFFF9A8D4, 0xFFFFF3F8],
  'Sunset': [0xFFEA580C, 0xFFF59E0B, 0xFFFFF7ED],
  'Monochrome': [0xFF111827, 0xFF6B7280, 0xFFF9FAFB],
  'Deep Navy': [0xFF1D4ED8, 0xFF1E293B, 0xFFF1F5F9],
  'Warm Sand': [0xFF92400E, 0xFFD6AA75, 0xFFFFFAF0],
};
