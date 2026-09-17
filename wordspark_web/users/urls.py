from django.urls import path
from . import views
from django.conf import settings
from django.conf.urls.static import static
from django.contrib.auth import views as auth_views
from django.urls import path, reverse_lazy


from .views import (
    RegisterView, CustomPasswordChangeView, CustomPasswordResetView,
    CustomPasswordResetConfirmView,UserLoginView, UserLogoutView, VerifyEmailView, ResendVerificationCodeView, settings_view)

app_name = 'users'

urlpatterns = [

    path('login/', UserLoginView.as_view(), name='login'),
    path('register/', RegisterView.as_view(), name='register'),
    path('verify-email/', VerifyEmailView.as_view(), name='verify_email'),
    path('resend-verification-code/', ResendVerificationCodeView.as_view(), name='resend_verification_code'),
    path('logout/', UserLogoutView.as_view(), name='logout'),
    path('password-change/', CustomPasswordChangeView.as_view(), name='password_change'),
        path(
            'password-reset/',
            CustomPasswordResetView.as_view(),
            name='password_reset'
        ),
        path(
            'password-reset/done/',
            auth_views.PasswordResetDoneView.as_view(
                template_name='password/password_reset_done.html'
            ),
            name='password_reset_done'
        ),
        path(
            'password-reset/confirm/<uidb64>/<token>/',
            CustomPasswordResetConfirmView.as_view(
                template_name='password/password_reset_confirm.html',
                success_url=reverse_lazy('users:password_reset_complete')
            ),
            name='password_reset_confirm'
        ),
        path(
            'password-reset/complete/',
            auth_views.PasswordResetCompleteView.as_view(
                template_name='password/password_reset_complete.html'
            ),
            name='password_reset_complete'
        ),
        path(
            'sifremi-unuttum/',
            CustomPasswordResetView.as_view(),
            name='password_reset'
        ),
        path(
            'sifremi-unuttum/gonderildi/',
            auth_views.PasswordResetDoneView.as_view(
                template_name='password/password_reset_done.html'
            ),
            name='password_reset_done'
        ),
        path(
            'sifremi-unuttum/onayla/<uidb64>/<token>/',
            CustomPasswordResetConfirmView.as_view(
                template_name='password/password_reset_confirm.html',
                success_url=reverse_lazy('users:password_reset_complete')
            ),
            name='password_reset_confirm'
        ),
        path(
            'sifremi-unuttum/tamamlandi/',
            auth_views.PasswordResetCompleteView.as_view(
                template_name='password/password_reset_complete.html'
            ),
            name='password_reset_complete'
        ),
        path('ayarlar/', settings_view, name='settings'),
]