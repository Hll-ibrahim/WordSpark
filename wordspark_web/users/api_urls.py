from django.urls import path
from rest_framework_simplejwt.views import (
    TokenObtainPairView,
    TokenRefreshView,
)
from .api_views import (
    RegisterAPIView, 
    VerifyEmailAPIView, 
    SettingsAPIView,
    PasswordResetRequestAPIView ,
    ChangePasswordAPIView
)

app_name = 'users_api'

urlpatterns = [
    # --- JWT TOKEN VE LOGIN İŞLEMLERİ ---
    # Kullanıcı adı ve şifre ile buraya POST isteği atılır, geriye Access ve Refresh token döner.
    path('auth/login/', TokenObtainPairView.as_view(), name='api_login'),
    
    # Access token süresi bittiğinde, eldeki Refresh token ile yenisinin alındığı rota.
    path('auth/token/refresh/', TokenRefreshView.as_view(), name='api_token_refresh'),
    
    # --- KULLANICI İŞLEMLERİ 
    path('auth/register/', RegisterAPIView.as_view(), name='api_register'),
    path('auth/verify-email/', VerifyEmailAPIView.as_view(), name='api_verify_email'),
    path('settings/', SettingsAPIView.as_view(), name='api_settings'),
    path('auth/password-reset/', PasswordResetRequestAPIView.as_view(), name='api_password_reset'),
    path('auth/change-password/', ChangePasswordAPIView.as_view(), name='api_change_password'),
]