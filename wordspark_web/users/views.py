from django.shortcuts import render
import secrets
from datetime import timedelta
import json
import random
import re
import time
from django.shortcuts import render, get_object_or_404
from django.db import models
from django.db.models import Sum, Avg, Count
from django.db.models import Count, Exists, OuterRef, Q, F, Sum, Avg
from django.contrib import messages
from django.contrib.auth.views import LoginView, LogoutView, PasswordChangeView, PasswordResetConfirmView, PasswordResetView
from django.contrib.auth.decorators import login_required
from django.contrib.auth.decorators import user_passes_test
from django.core.mail import send_mail
from django.shortcuts import redirect, render,get_object_or_404
from django.template.loader import render_to_string
from django.utils import timezone
import pytz
from django.views import View
from django.views.decorators.csrf import ensure_csrf_cookie
from django.views.generic import CreateView, FormView
from django.urls import reverse_lazy
from django.http import JsonResponse
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated, IsAdminUser
from rest_framework.views import APIView
from rest_framework.exceptions import PermissionDenied
from rest_framework.mixins import CreateModelMixin, DestroyModelMixin, ListModelMixin
from collections import defaultdict
from .models import (
    EmailVerification, User, UserTargetLanguage, ROLE_CHOICES, LANGUAGE_CHOICES, UserSettings
)
from django.core.cache import cache
from .forms import CustomPasswordChangeForm, EmailVerificationForm, LoginForm, RegisterForm

# Create your views here.

class RegisterView(CreateView):
    form_class = RegisterForm
    template_name = 'register.html'

    def dispatch(self, request, *args, **kwargs):
        if request.user.is_authenticated:
            return redirect('users:login')
        return super().dispatch(request, *args, **kwargs)

    def form_valid(self, form):
        user = form.save(commit=False)
        user.is_active = False
        user.save()
        now = timezone.now()
        code = f"{secrets.randbelow(1_000_000):06d}"
        EmailVerification.objects.create(
            user=user,
            code=code,
            expires_at=now + timedelta(minutes=5)
        )
        self.request.session['verification_user_id'] = user.id
        html_message = render_to_string(
            'password/email_verification.html',
            {
                'username': user.get_username(),
                'code': code,
            }
        )

        send_mail(
            subject='WordSpark - E-posta Doğrulama',
            message=(
                f'Merhaba {user.get_username()},\n\n'
                f'WordSpark doğrulama kodunuz: {code}\n\n'
                'Bu kod 5 dakika boyunca geçerlidir.'
            ),
            from_email=None,
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        messages.success(self.request, 'A verification code has been sent to your email.')
        return redirect('users:verify_email')


class UserLoginView(LoginView):
    template_name = 'login.html'
    authentication_form = LoginForm
    redirect_authenticated_user = True


    def get_success_url(self):
        if self.request.user.is_superuser:
           return reverse_lazy('admin_panel:admin_dashboard')
        return super().get_success_url()

    # HATA AYIKLAMA İÇİN GEÇİCİ OLARAK EKLENEN METOT
    def form_invalid(self, form):
        username_input = form.data.get('username')
        print(f"\n--- GİRİŞ DENEMESİ ---")
        print(f"Girilen Kullanıcı Adı/Değer: {username_input}")
        
        # Veritabanında bu kullanıcı var mı?
        user_exists = User.objects.filter(username=username_input).exists()
        print(f"Kullanıcı veritabanında mevcut mu?: {user_exists}")
        
        if user_exists:
            user_obj = User.objects.get(username=username_input)
            print(f"Kullanıcının is_active durumu: {user_obj.is_active}")
            print(f"Şifre hash'li mi? (pbkdf2 ile mi başlıyor?): {user_obj.password.startswith('pbkdf2_')}")
        else:
            print("DİKKAT: Kullanıcı bulunamadı. AUTH_USER_MODEL ayarını veya veritabanı tablosunu kontrol edin.")
        print(f"----------------------\n")
        
        return super().form_invalid(form)
    
from django.core.cache import cache

class VerifyEmailView(FormView):
    form_class = EmailVerificationForm
    template_name = 'verify_email.html'

    def dispatch(self, request, *args, **kwargs):
        if not request.session.get('verification_user_id'):
            return redirect('users:register')
        return super().dispatch(request, *args, **kwargs)

    def form_valid(self, form):
        user_id = self.request.session.get('verification_user_id')
        code = form.cleaned_data['code']

        # 1. Brute-force kontrolü
        cache_key = f"verify_web_attempts_{user_id}"
        attempts = cache.get(cache_key, 0)

        if attempts >= 5:
            form.add_error('code', 'Çok fazla hatalı deneme yaptınız. Lütfen 15 dakika sonra tekrar deneyin.')
            return self.form_invalid(form)

        # 2. Kod kontrolü
        verification = (
            EmailVerification.objects
            .filter(user_id=user_id, code=code, verified_at__isnull=True, expires_at__gt=timezone.now())
            .select_related('user')
            .first()
        )
        if verification is None:
            cache.set(cache_key, attempts + 1, timeout=900)
            kalan = 4 - attempts
            form.add_error('code', f'Geçersiz veya süresi dolmuş doğrulama kodu. Kalan deneme: {max(0, kalan)}')
            return self.form_invalid(form)

        # 3. Başarılıysa sayacı sıfırla
        cache.delete(cache_key)

        user = verification.user
        user.is_active = True
        user.save(update_fields=['is_active'])
        verification.verified_at = timezone.now()
        verification.save(update_fields=['verified_at'])
        self.request.session.pop('verification_user_id', None)
        messages.success(self.request, 'Your email has been verified successfully.')
        return redirect('users:login')

class ResendVerificationCodeView(View):
    def post(self, request, *args, **kwargs):
        user_id = request.session.get('verification_user_id')
        if not user_id:
            return redirect('users:register')

        user = User.objects.filter(id=user_id, is_active=False).first()

        if user is None:
            request.session.pop('verification_user_id', None)
            return redirect('users:register')

        now = timezone.now()
        EmailVerification.objects.filter(user=user, verified_at__isnull=True).update(expires_at=now)

        code = f"{secrets.randbelow(1_000_000):06d}"
        EmailVerification.objects.create(
            user=user,
            code=code,
            expires_at=now + timedelta(minutes=5)
        )
        html_message = render_to_string(
            'password/email_verification.html',
            {
                'username': user.get_username(),
                'code': code,
            }
        )

        send_mail(
            subject='WordSpark - E-posta Doğrulama Kodunuz',
            message=(
                f'Merhaba {user.get_username()},\n\n'
                f'Yeni doğrulama kodunuz: {code}\n\n'
                'Bu kod 5 dakika boyunca geçerlidir.'
            ),
            from_email=None,
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )
        messages.success(request, 'A new verification code has been sent.')
        return redirect('users:verify_email')


class UserLogoutView(LogoutView):
    next_page = reverse_lazy('users:login')
    
class CustomPasswordChangeView(PasswordChangeView):
    template_name = 'password/password_change.html'
    form_class = CustomPasswordChangeForm
    success_url = reverse_lazy('profile')

    def form_valid(self, form):
        response = super().form_valid(form)

        html_message = render_to_string(
            'password/password_reset_email.html',
            {
                'user': self.request.user,
                'password_changed': True,
            }
        )

        send_mail(
            subject='WordSpark - Şifreniz Değiştirildi',
            message=(
                f'Merhaba {self.request.user.get_username()},\n\n'
                'WordSpark hesabınızın şifresi başarıyla değiştirildi.\n\n'
                'Bu işlemi siz yapmadıysanız hesabınızın güvenliğini kontrol etmenizi öneririz.'
            ),
            from_email=None,
            recipient_list=[self.request.user.email],
            html_message=html_message,
            fail_silently=False,
        )

        return response
    
class CustomPasswordResetView(PasswordResetView):
    template_name = 'password/password_reset.html'
    email_template_name = 'password/password_reset_email.txt'
    html_email_template_name = 'password/password_reset_email.html'
    subject_template_name = 'password/password_reset_subject.txt'
    success_url = reverse_lazy('users:password_reset_done')


class CustomPasswordResetConfirmView(PasswordResetConfirmView):

    def form_valid(self, form):
        response = super().form_valid(form)

        html_message = render_to_string(
            'password/password_reset_email.html',
            {
                'user': form.user,
                'password_changed': True,
            }
        )

        send_mail(
            subject='WordSpark - Şifreniz Değiştirildi',
            message=(
                f'Merhaba {form.user.get_username()},\n\n'
                'WordSpark hesabınızın şifresi başarıyla değiştirildi.\n\n'
                'Bu işlemi siz yapmadıysanız hesabınızın güvenliğini kontrol etmenizi öneririz.'
            ),
            from_email=None,
            recipient_list=[form.user.email],
            html_message=html_message,
            fail_silently=False,
        )

        return response

@login_required
def settings_view(request):
    settings_obj, created = UserSettings.objects.get_or_create(user=request.user)

    if request.method == 'POST':
        settings_obj.theme = request.POST.get('theme', 'light')
        settings_obj.study_reminders = request.POST.get('study_reminders') == 'True'
        settings_obj.quiz_notifications = request.POST.get('quiz_notifications') == 'True'
        settings_obj.auto_card_transition = request.POST.get('auto_card_transition') == 'True'
        settings_obj.transition_duration = int(request.POST.get('transition_duration', 5))
        settings_obj.shuffle_cards = request.POST.get('shuffle_cards') == 'True'
        settings_obj.sound_effects = request.POST.get('sound_effects') == 'True'
        settings_obj.pronunciations = request.POST.get('pronunciations') == 'True'
        
        settings_obj.save()
        messages.success(request, 'Ayarlarınız başarıyla güncellendi.')
        return redirect('users:settings')

    context = {'settings': settings_obj}
    return render(request, 'settings.html', context)