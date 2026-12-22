import '../../models/category_model.dart';

/// Complete personal-finance & ledger category taxonomy with nested subcategories.
/// Preserves legacy IDs (`food`, `shopping`, `salary`, `transport`, `utilities`,
/// `healthcare`, `entertainment`, `housing`, `freelance`, `investments`, `opening_balance`)
/// so existing Supabase transactions map cleanly without data loss.
class DefaultCategories {
  DefaultCategories._();

  static const List<CategoryModel> all = [
    // =========================================================================
    // EXPENSE CATEGORIES (14 top-level + 61 subcategories)
    // =========================================================================

    // 1. Food & Dining
    CategoryModel(id: 'food', name: 'Food & Dining', type: 'expense', iconName: 'restaurant', colorHex: '#F97316', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'food_groceries', parentId: 'food', name: 'Groceries & Supermarket', type: 'expense', iconName: 'shopping_cart', colorHex: '#F97316', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'food_restaurants', parentId: 'food', name: 'Restaurants & Cafes', type: 'expense', iconName: 'restaurant', colorHex: '#F97316', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'food_delivery', parentId: 'food', name: 'Food Delivery', type: 'expense', iconName: 'delivery_dining', colorHex: '#F97316', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'food_tiffin', parentId: 'food', name: 'Tiffin & Street Food', type: 'expense', iconName: 'fastfood', colorHex: '#F97316', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'food_coffee', parentId: 'food', name: 'Coffee, Tea & Bakery', type: 'expense', iconName: 'local_cafe', colorHex: '#F97316', sortOrder: 5, isDefault: true),
    CategoryModel(id: 'food_alcohol', parentId: 'food', name: 'Alcohol & Bars', type: 'expense', iconName: 'local_bar', colorHex: '#F97316', sortOrder: 6, isDefault: true),

    // 2. Housing & Rent
    CategoryModel(id: 'housing', name: 'Housing & Rent', type: 'expense', iconName: 'home', colorHex: '#6366F1', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'housing_rent', parentId: 'housing', name: 'Apartment Rent / EMI', type: 'expense', iconName: 'apartment', colorHex: '#6366F1', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'housing_maintenance', parentId: 'housing', name: 'Society & Maintenance', type: 'expense', iconName: 'home_work', colorHex: '#6366F1', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'housing_repairs', parentId: 'housing', name: 'Home Repairs & Plumbing', type: 'expense', iconName: 'handyman', colorHex: '#6366F1', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'housing_furniture', parentId: 'housing', name: 'Furniture & Appliances', type: 'expense', iconName: 'chair', colorHex: '#6366F1', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'housing_tax', parentId: 'housing', name: 'Property Tax & Insurance', type: 'expense', iconName: 'receipt_long', colorHex: '#6366F1', sortOrder: 5, isDefault: true),

    // 3. Transportation
    CategoryModel(id: 'transport', name: 'Transportation', type: 'expense', iconName: 'directions_car', colorHex: '#3B82F6', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'transport_fuel', parentId: 'transport', name: 'Fuel & EV Charging', type: 'expense', iconName: 'local_gas_station', colorHex: '#3B82F6', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'transport_cab', parentId: 'transport', name: 'Cab, Auto & Ride-Hailing', type: 'expense', iconName: 'local_taxi', colorHex: '#3B82F6', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'transport_transit', parentId: 'transport', name: 'Metro, Bus & Train', type: 'expense', iconName: 'directions_transit', colorHex: '#3B82F6', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'transport_service', parentId: 'transport', name: 'Vehicle Service & Wash', type: 'expense', iconName: 'car_repair', colorHex: '#3B82F6', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'transport_tolls', parentId: 'transport', name: 'Parking, Tolls & FASTag', type: 'expense', iconName: 'local_parking', colorHex: '#3B82F6', sortOrder: 5, isDefault: true),
    CategoryModel(id: 'transport_insurance', parentId: 'transport', name: 'Vehicle Insurance', type: 'expense', iconName: 'verified_user', colorHex: '#3B82F6', sortOrder: 6, isDefault: true),

    // 4. Utilities & Bills
    CategoryModel(id: 'utilities', name: 'Utilities & Bills', type: 'expense', iconName: 'bolt', colorHex: '#06B6D4', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'utilities_electricity', parentId: 'utilities', name: 'Electricity Bill', type: 'expense', iconName: 'bolt', colorHex: '#06B6D4', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'utilities_water_gas', parentId: 'utilities', name: 'Water & Cooking Gas', type: 'expense', iconName: 'water_drop', colorHex: '#06B6D4', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'utilities_mobile', parentId: 'utilities', name: 'Mobile Recharge & Postpaid', type: 'expense', iconName: 'smartphone', colorHex: '#06B6D4', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'utilities_internet', parentId: 'utilities', name: 'Wi-Fi & Broadband', type: 'expense', iconName: 'wifi', colorHex: '#06B6D4', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'utilities_cable', parentId: 'utilities', name: 'DTH & Cable TV', type: 'expense', iconName: 'tv', colorHex: '#06B6D4', sortOrder: 5, isDefault: true),

    // 5. Shopping & Lifestyle
    CategoryModel(id: 'shopping', name: 'Shopping & Lifestyle', type: 'expense', iconName: 'shopping_bag', colorHex: '#EC4899', sortOrder: 5, isDefault: true),
    CategoryModel(id: 'shopping_clothing', parentId: 'shopping', name: 'Clothing & Footwear', type: 'expense', iconName: 'checkroom', colorHex: '#EC4899', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'shopping_electronics', parentId: 'shopping', name: 'Electronics & Gadgets', type: 'expense', iconName: 'devices', colorHex: '#EC4899', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'shopping_online', parentId: 'shopping', name: 'Online Marketplaces', type: 'expense', iconName: 'local_mall', colorHex: '#EC4899', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'shopping_home_decor', parentId: 'shopping', name: 'Home Decor & Supplies', type: 'expense', iconName: 'weekend', colorHex: '#EC4899', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'shopping_accessories', parentId: 'shopping', name: 'Jewelry & Accessories', type: 'expense', iconName: 'watch', colorHex: '#EC4899', sortOrder: 5, isDefault: true),

    // 6. Healthcare & Wellness
    CategoryModel(id: 'healthcare', name: 'Healthcare & Wellness', type: 'expense', iconName: 'medical_services', colorHex: '#EF4444', sortOrder: 6, isDefault: true),
    CategoryModel(id: 'healthcare_doctor', parentId: 'healthcare', name: 'Doctor & Consultation', type: 'expense', iconName: 'local_hospital', colorHex: '#EF4444', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'healthcare_pharmacy', parentId: 'healthcare', name: 'Pharmacy & Medicines', type: 'expense', iconName: 'medication', colorHex: '#EF4444', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'healthcare_diagnostics', parentId: 'healthcare', name: 'Lab Tests & Diagnostics', type: 'expense', iconName: 'biotech', colorHex: '#EF4444', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'healthcare_dental', parentId: 'healthcare', name: 'Dental & Optical', type: 'expense', iconName: 'visibility', colorHex: '#EF4444', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'healthcare_fitness', parentId: 'healthcare', name: 'Gym, Yoga & Fitness', type: 'expense', iconName: 'fitness_center', colorHex: '#EF4444', sortOrder: 5, isDefault: true),
    CategoryModel(id: 'healthcare_insurance', parentId: 'healthcare', name: 'Health Insurance', type: 'expense', iconName: 'health_and_safety', colorHex: '#EF4444', sortOrder: 6, isDefault: true),

    // 7. Entertainment & Media
    CategoryModel(id: 'entertainment', name: 'Entertainment & Media', type: 'expense', iconName: 'movie', colorHex: '#8B5CF6', sortOrder: 7, isDefault: true),
    CategoryModel(id: 'entertainment_streaming', parentId: 'entertainment', name: 'Streaming & OTT', type: 'expense', iconName: 'live_tv', colorHex: '#8B5CF6', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'entertainment_movies', parentId: 'entertainment', name: 'Movies & Live Events', type: 'expense', iconName: 'theaters', colorHex: '#8B5CF6', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'entertainment_gaming', parentId: 'entertainment', name: 'Gaming & Apps', type: 'expense', iconName: 'sports_esports', colorHex: '#8B5CF6', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'entertainment_books', parentId: 'entertainment', name: 'Books & Music', type: 'expense', iconName: 'library_music', colorHex: '#8B5CF6', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'entertainment_hobbies', parentId: 'entertainment', name: 'Hobbies & Sports', type: 'expense', iconName: 'sports_tennis', colorHex: '#8B5CF6', sortOrder: 5, isDefault: true),

    // 8. Subscriptions & SaaS
    CategoryModel(id: 'subscriptions', name: 'Subscriptions & SaaS', type: 'expense', iconName: 'autorenew', colorHex: '#0EA5E9', sortOrder: 8, isDefault: true),
    CategoryModel(id: 'subscriptions_software', parentId: 'subscriptions', name: 'Cloud & Software', type: 'expense', iconName: 'cloud', colorHex: '#0EA5E9', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'subscriptions_ai', parentId: 'subscriptions', name: 'AI & Productivity Tools', type: 'expense', iconName: 'auto_awesome', colorHex: '#0EA5E9', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'subscriptions_memberships', parentId: 'subscriptions', name: 'News & Memberships', type: 'expense', iconName: 'card_membership', colorHex: '#0EA5E9', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'subscriptions_music', parentId: 'subscriptions', name: 'Music & Podcasts', type: 'expense', iconName: 'headphones', colorHex: '#0EA5E9', sortOrder: 4, isDefault: true),

    // 9. Travel & Vacation
    CategoryModel(id: 'travel', name: 'Travel & Vacation', type: 'expense', iconName: 'flight', colorHex: '#10B981', sortOrder: 9, isDefault: true),
    CategoryModel(id: 'travel_flights', parentId: 'travel', name: 'Flights & Intercity Trains', type: 'expense', iconName: 'flight_takeoff', colorHex: '#10B981', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'travel_hotels', parentId: 'travel', name: 'Hotels & Stays', type: 'expense', iconName: 'hotel', colorHex: '#10B981', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'travel_local', parentId: 'travel', name: 'Rentals & Local Transit', type: 'expense', iconName: 'luggage', colorHex: '#10B981', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'travel_tours', parentId: 'travel', name: 'Sightseeing & Tours', type: 'expense', iconName: 'explore', colorHex: '#10B981', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'travel_visa', parentId: 'travel', name: 'Visa & Travel Insurance', type: 'expense', iconName: 'badge', colorHex: '#10B981', sortOrder: 5, isDefault: true),

    // 10. Education & Learning
    CategoryModel(id: 'education', name: 'Education & Learning', type: 'expense', iconName: 'school', colorHex: '#EAB308', sortOrder: 10, isDefault: true),
    CategoryModel(id: 'education_tuition', parentId: 'education', name: 'Tuition & School Fees', type: 'expense', iconName: 'account_balance', colorHex: '#EAB308', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'education_courses', parentId: 'education', name: 'Courses & Certifications', type: 'expense', iconName: 'workspace_premium', colorHex: '#EAB308', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'education_books', parentId: 'education', name: 'Books & Stationery', type: 'expense', iconName: 'menu_book', colorHex: '#EAB308', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'education_coaching', parentId: 'education', name: 'Coaching & Workshops', type: 'expense', iconName: 'cast_for_education', colorHex: '#EAB308', sortOrder: 4, isDefault: true),

    // 11. Personal Care
    CategoryModel(id: 'personal_care', name: 'Personal Care', type: 'expense', iconName: 'spa', colorHex: '#F43F5E', sortOrder: 11, isDefault: true),
    CategoryModel(id: 'personal_salon', parentId: 'personal_care', name: 'Salon, Haircut & Grooming', type: 'expense', iconName: 'content_cut', colorHex: '#F43F5E', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'personal_skincare', parentId: 'personal_care', name: 'Skincare & Cosmetics', type: 'expense', iconName: 'face', colorHex: '#F43F5E', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'personal_spa', parentId: 'personal_care', name: 'Spa & Wellness', type: 'expense', iconName: 'spa', colorHex: '#F43F5E', sortOrder: 3, isDefault: true),

    // 12. Family & Kids
    CategoryModel(id: 'family', name: 'Family & Kids', type: 'expense', iconName: 'family_restroom', colorHex: '#84CC16', sortOrder: 12, isDefault: true),
    CategoryModel(id: 'family_childcare', parentId: 'family', name: 'Childcare & Babysitting', type: 'expense', iconName: 'child_care', colorHex: '#84CC16', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'family_kids', parentId: 'family', name: 'Kids Supplies & Toys', type: 'expense', iconName: 'toys', colorHex: '#84CC16', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'family_support', parentId: 'family', name: 'Family Support & Allowance', type: 'expense', iconName: 'diversity_1', colorHex: '#84CC16', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'family_pets', parentId: 'family', name: 'Pet Care & Vet', type: 'expense', iconName: 'pets', colorHex: '#84CC16', sortOrder: 4, isDefault: true),

    // 13. Financial, EMI & Taxes
    CategoryModel(id: 'financial', name: 'Financial, EMI & Taxes', type: 'expense', iconName: 'account_balance', colorHex: '#64748B', sortOrder: 13, isDefault: true),
    CategoryModel(id: 'financial_emi', parentId: 'financial', name: 'Loan & Credit Card EMI', type: 'expense', iconName: 'credit_card', colorHex: '#64748B', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'financial_fees', parentId: 'financial', name: 'Bank Charges & Interest', type: 'expense', iconName: 'percent', colorHex: '#64748B', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'financial_tax', parentId: 'financial', name: 'Income Tax & GST', type: 'expense', iconName: 'gavel', colorHex: '#64748B', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'financial_insurance', parentId: 'financial', name: 'Life & Term Insurance', type: 'expense', iconName: 'shield', colorHex: '#64748B', sortOrder: 4, isDefault: true),

    // 14. Gifts, Donations & Misc
    CategoryModel(id: 'gifts', name: 'Gifts & Miscellaneous', type: 'expense', iconName: 'card_giftcard', colorHex: '#EC4899', sortOrder: 14, isDefault: true),
    CategoryModel(id: 'gifts_presents', parentId: 'gifts', name: 'Gifts & Celebrations', type: 'expense', iconName: 'card_giftcard', colorHex: '#EC4899', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'gifts_charity', parentId: 'gifts', name: 'Charity & Donations', type: 'expense', iconName: 'volunteer_activism', colorHex: '#EC4899', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'gifts_festivals', parentId: 'gifts', name: 'Festivals & Events', type: 'expense', iconName: 'celebration', colorHex: '#EC4899', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'gifts_misc', parentId: 'gifts', name: 'General Miscellaneous', type: 'expense', iconName: 'category', colorHex: '#64748B', sortOrder: 4, isDefault: true),

    // =========================================================================
    // INCOME CATEGORIES (6 top-level + 20 subcategories)
    // =========================================================================

    // 1. Salary & Wages
    CategoryModel(id: 'salary', name: 'Salary & Wages', type: 'income', iconName: 'payments', colorHex: '#10B981', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'salary_monthly', parentId: 'salary', name: 'Monthly Salary', type: 'income', iconName: 'payments', colorHex: '#10B981', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'salary_bonus', parentId: 'salary', name: 'Bonus & Incentives', type: 'income', iconName: 'star', colorHex: '#10B981', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'salary_overtime', parentId: 'salary', name: 'Overtime & Allowances', type: 'income', iconName: 'schedule', colorHex: '#10B981', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'salary_reimbursement', parentId: 'salary', name: 'Expense Reimbursements', type: 'income', iconName: 'receipt', colorHex: '#10B981', sortOrder: 4, isDefault: true),

    // 2. Freelance & Consulting
    CategoryModel(id: 'freelance', name: 'Freelance & Consulting', type: 'income', iconName: 'laptop_mac', colorHex: '#06B6D4', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'freelance_invoices', parentId: 'freelance', name: 'Client Invoices', type: 'income', iconName: 'description', colorHex: '#06B6D4', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'freelance_consulting', parentId: 'freelance', name: 'Consulting & Advisory', type: 'income', iconName: 'support_agent', colorHex: '#06B6D4', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'freelance_gig', parentId: 'freelance', name: 'Side Hustle & Gig Work', type: 'income', iconName: 'work', colorHex: '#06B6D4', sortOrder: 3, isDefault: true),

    // 3. Business & Sales
    CategoryModel(id: 'business', name: 'Business & Sales', type: 'income', iconName: 'storefront', colorHex: '#3B82F6', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'business_sales', parentId: 'business', name: 'Product Sales', type: 'income', iconName: 'point_of_sale', colorHex: '#3B82F6', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'business_services', parentId: 'business', name: 'Service Revenue', type: 'income', iconName: 'handshake', colorHex: '#3B82F6', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'business_commission', parentId: 'business', name: 'Commissions & Royalties', type: 'income', iconName: 'monetization_on', colorHex: '#3B82F6', sortOrder: 3, isDefault: true),

    // 4. Investments & Returns
    CategoryModel(id: 'investments', name: 'Investments & Returns', type: 'income', iconName: 'trending_up', colorHex: '#8B5CF6', sortOrder: 4, isDefault: true),
    CategoryModel(id: 'investments_dividends', parentId: 'investments', name: 'Dividends & Stocks', type: 'income', iconName: 'candlestick_chart', colorHex: '#8B5CF6', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'investments_mf', parentId: 'investments', name: 'Mutual Funds & SIP Gains', type: 'income', iconName: 'pie_chart', colorHex: '#8B5CF6', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'investments_interest', parentId: 'investments', name: 'FD & Savings Interest', type: 'income', iconName: 'savings', colorHex: '#8B5CF6', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'investments_crypto', parentId: 'investments', name: 'Crypto & Digital Assets', type: 'income', iconName: 'currency_bitcoin', colorHex: '#8B5CF6', sortOrder: 4, isDefault: true),

    // 5. Rental & Property
    CategoryModel(id: 'rental_income', name: 'Rental & Property', type: 'income', iconName: 'apartment', colorHex: '#6366F1', sortOrder: 5, isDefault: true),
    CategoryModel(id: 'rental_residential', parentId: 'rental_income', name: 'Residential Rent', type: 'income', iconName: 'home', colorHex: '#6366F1', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'rental_commercial', parentId: 'rental_income', name: 'Commercial Rent', type: 'income', iconName: 'business', colorHex: '#6366F1', sortOrder: 2, isDefault: true),

    // 6. Refunds, Gifts & Other
    CategoryModel(id: 'other_income', name: 'Refunds, Gifts & Other', type: 'income', iconName: 'redeem', colorHex: '#84CC16', sortOrder: 6, isDefault: true),
    CategoryModel(id: 'other_cashback', parentId: 'other_income', name: 'Cashback & Rewards', type: 'income', iconName: 'loyalty', colorHex: '#84CC16', sortOrder: 1, isDefault: true),
    CategoryModel(id: 'other_tax_refund', parentId: 'other_income', name: 'Tax & Order Refunds', type: 'income', iconName: 'currency_exchange', colorHex: '#84CC16', sortOrder: 2, isDefault: true),
    CategoryModel(id: 'other_gifts', parentId: 'other_income', name: 'Gifts Received', type: 'income', iconName: 'card_giftcard', colorHex: '#84CC16', sortOrder: 3, isDefault: true),
    CategoryModel(id: 'opening_balance', parentId: 'other_income', name: 'Opening Balance', type: 'income', iconName: 'account_balance_wallet', colorHex: '#10B981', sortOrder: 4, isDefault: true),
  ];
}
