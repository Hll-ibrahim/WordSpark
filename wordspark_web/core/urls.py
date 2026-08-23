from django.urls import path
from .views import (
    dashboard_view,
    RegisterView,
    UserLoginView,
    VerifyEmailView,
    ResendVerificationCodeView,
    UserLogoutView,
)

urlpatterns = [
    path('', dashboard_view, name='home'),
    path('login/', UserLoginView.as_view(), name='login'),
    path('register/', RegisterView.as_view(), name='register'),
    path('verify-email/', VerifyEmailView.as_view(), name='verify_email'),
    path('resend-verification-code/', ResendVerificationCodeView.as_view(), name='resend_verification_code'),
    path('logout/', UserLogoutView.as_view(), name='logout'),
]