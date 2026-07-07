class AppConstants {
  static const String appName = 'SmartSpend AI';
  
  // Storage Keys
  static const String keyThemeMode = 'theme_mode';
  static const String keyCurrency = 'selected_currency';
  static const String keyUserSalary = 'user_salary';
  static const String keyCategoryBudgets = 'category_budgets';
  static const String keyTransactions = 'user_transactions';
  static const String keySavingsGoals = 'savings_goals';
  static const String keyChatHistory = 'chat_history';
  static const String keyAuthUser = 'auth_user';
  static const String keyRememberMe = 'remember_me';

  // API Config (for Spring Boot integration)
  static const String apiBaseUrl = 'https://api.smartspend.ai/v1'; // Fallback / local dev URL
  static const String apiLogin = '/auth/login';
  static const String apiRegister = '/auth/register';
  static const String apiBudget = '/budgets';
  static const String apiExpenses = '/expenses';
  static const String apiSavings = '/savings';
  static const String apiAiChat = '/ai/chat';
  static const String apiAiPredict = '/ai/predict';

  // Default Categories
  static const String catShopping = 'Shopping';
  static const String catFood = 'Food';
  static const String catTravel = 'Travel';
  static const String catEntertainment = 'Entertainment';
  static const String catBills = 'Bills';
  static const String catHealthcare = 'Healthcare';
  static const String catEducation = 'Education';
  static const String catGroceries = 'Groceries';
  static const String catOthers = 'Others';

  static const List<String> defaultCategories = [
    catShopping,
    catFood,
    catTravel,
    catEntertainment,
    catBills,
    catHealthcare,
    catEducation,
    catGroceries,
    catOthers,
  ];

  // Default Currencies
  static const String currencyUSD = 'USD (\$)';
  static const String currencyEUR = 'EUR (€)';
  static const String currencyINR = 'INR (₹)';
  static const String currencyGBP = 'GBP (£)';
  static const String currencyJPY = 'JPY (¥)';

  static const List<String> availableCurrencies = [
    currencyUSD,
    currencyEUR,
    currencyINR,
    currencyGBP,
    currencyJPY,
  ];
}
