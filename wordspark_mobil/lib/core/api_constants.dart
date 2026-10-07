class ApiConstants {
  static const String hostUrl = "http://127.0.0.1:8000";
  static const String baseUrl = "$hostUrl/api";

  static const String login =
      "$baseUrl/users/auth/login/";

  static const String refreshToken =
      "$baseUrl/users/auth/token/refresh/";

  static const String register =
      "$baseUrl/users/auth/register/";

  static const String verifyEmail =
      "$baseUrl/users/auth/verify-email/";

  static const String passwordReset = 
      "$baseUrl/users/auth/password-reset/";

  static const String changePassword = 
      "$baseUrl/users/auth/change-password/";

  static const String settings =
      "$baseUrl/users/settings/";

  static const String categories =
      "$baseUrl/card/categories/";

  static const String decks =
      "$baseUrl/card/decks/";

  static const String cards =
      "$baseUrl/card/cards/";

  static const String quizzes =
      "$baseUrl/card/quizzes/";

  static const String startQuiz =
      "$baseUrl/card/quizzes/start-quiz/";

  static const String dashboard =
      "$baseUrl/card/dashboard/";

  static const String favoriteDecks =
      "$baseUrl/activity/favorite-decks/";

  static const String favoriteCards =
      "$baseUrl/activity/favorite-cards/";

  static const String deckProgress =
      "$baseUrl/activity/deck-progress/";

  static const String cardProgress =
      "$baseUrl/activity/card-progress/";

  static const String learningActivities =
      "$baseUrl/activity/learning-activities/";

  static const String studySessions =
      "$baseUrl/activity/study-sessions/";
      static const String getProfile = 
      "$baseUrl/card/profile/me/";
}
