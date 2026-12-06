import token

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from django.core.mail import send_mail
from django.template.loader import render_to_string
from django.utils import timezone
from datetime import timedelta
from django.contrib.auth.tokens import default_token_generator
from django.utils.http import urlsafe_base64_encode
from django.utils.encoding import force_bytes
import secrets
import os
from django.core.cache import cache
from .models import EmailVerification, User, UserSettings
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError

class RegisterAPIView(APIView):
    def post(self, request):
        username = (request.data.get('username') or '').strip()
        email = (request.data.get('email') or '').strip()
        password = request.data.get('password')

        if not username or not email or not password:
            return Response(
                {'error': 'Kullanıcı adı, e-posta ve şifre zorunludur.'},
                status=status.HTTP_400_BAD_REQUEST
            )

        if User.objects.filter(username=username).exists():
            return Response(
                {'error': 'Bu kullanıcı adı zaten alınmış.'},
                status=status.HTTP_400_BAD_REQUEST
            )

        if User.objects.filter(email=email).exists():
            return Response(
                {'error': 'Bu e-posta zaten kayıtlı.'},
                status=status.HTTP_400_BAD_REQUEST
            )

        # Django'nun settings.py içindeki şifre kurallarını çalıştır
        try:
            validate_password(password)
        except ValidationError as e:
            return Response({'error': e.messages[0]}, status=status.HTTP_400_BAD_REQUEST)

        # Kullanıcıyı pasif olarak oluştur
        user = User.objects.create_user(username=username, email=email, password=password)
        user.is_active = False
        user.save()

        # Doğrulama Kodu Üret
        now = timezone.now()
        code = f"{secrets.randbelow(1_000_000):06d}"
        EmailVerification.objects.create(
            user=user,
            code=code,
            expires_at=now + timedelta(minutes=5)
        )

        # E-posta Gönderimi
        html_message = render_to_string(
            'password/email_verification.html',
            {'username': user.get_username(), 'code': code}
        )

        send_mail(
            subject='WordSpark - E-posta Doğrulama',
            message=f'Merhaba {user.get_username()},\n\nWordSpark doğrulama kodunuz: {code}\n\nBu kod 5 dakika boyunca geçerlidir.',
            from_email=None,
            recipient_list=[user.email],
            html_message=html_message,
            fail_silently=False,
        )

        return Response({
            'message': 'Kayıt başarılı. Doğrulama kodu e-postanıza gönderildi.',
            'email': user.email
        }, status=status.HTTP_201_CREATED)


class VerifyEmailAPIView(APIView):
    def post(self, request):
        email = request.data.get('email')
        code = request.data.get('code')

        if not email or not code:
            return Response({'error': 'E-posta ve doğrulama kodu gereklidir.'}, status=status.HTTP_400_BAD_REQUEST)

        # 1. Brute-force kontrolü (15 dakika = 900 saniye kilit)
        cache_key = f"verify_api_attempts_{email}"
        attempts = cache.get(cache_key, 0)

        if attempts >= 5:
            return Response(
                {'error': 'Çok fazla hatalı deneme yaptınız. Lütfen 15 dakika sonra tekrar deneyin.'},
                status=status.HTTP_429_TOO_MANY_REQUESTS
            )

        # 2. Kod kontrolü
        verification = EmailVerification.objects.filter(
            user__email=email, 
            code=code, 
            verified_at__isnull=True, 
            expires_at__gt=timezone.now()
        ).select_related('user').first()

        if not verification:
            # Hatalı deneme sayacını artır
            cache.set(cache_key, attempts + 1, timeout=900)
            kalan = 4 - attempts
            return Response(
                {'error': f'Geçersiz veya süresi dolmuş doğrulama kodu. Kalan deneme: {max(0, kalan)}'},
                status=status.HTTP_400_BAD_REQUEST
            )

        # 3. Başarılıysa sayacı sıfırla ve kullanıcıyı aktifleştir
        cache.delete(cache_key)

        user = verification.user
        user.is_active = True
        user.save(update_fields=['is_active'])

        verification.verified_at = timezone.now()
        verification.save(update_fields=['verified_at'])

        return Response({'message': 'E-postanız başarıyla doğrulandı. Artık giriş yapabilirsiniz.'}, status=status.HTTP_200_OK)


class SettingsAPIView(APIView):
    # Bu route'a sadece Token sahibi (giriş yapmış) kullanıcılar erişebilir
    permission_classes = [IsAuthenticated]

    def get(self, request):
        settings_obj, _ = UserSettings.objects.get_or_create(user=request.user)
        data = {
            'theme': settings_obj.theme,
            'study_reminders': settings_obj.study_reminders,
            'quiz_notifications': settings_obj.quiz_notifications,
            'auto_card_transition': settings_obj.auto_card_transition,
            'transition_duration': settings_obj.transition_duration,
            'shuffle_cards': settings_obj.shuffle_cards,
            'sound_effects': settings_obj.sound_effects,
            'pronunciations': settings_obj.pronunciations,
        }
        return Response(data, status=status.HTTP_200_OK)

    def post(self, request):
        settings_obj, _ = UserSettings.objects.get_or_create(user=request.user)

        # transition_duration sayısal doğrulama
        if 'transition_duration' in request.data:
            try:
                duration = int(request.data.get('transition_duration'))
                if duration < 1 or duration > 60:
                    return Response(
                        {'error': 'Geçiş süresi 1 ile 60 saniye arasında olmalıdır.'},
                        status=status.HTTP_400_BAD_REQUEST
                    )
                settings_obj.transition_duration = duration
            except (ValueError, TypeError):
                return Response(
                    {'error': 'transition_duration sayısal bir değer olmalıdır.'},
                    status=status.HTTP_400_BAD_REQUEST
                )

        # Boolean yardımcısı (JSON'dan bool veya "true"/"false" string gelebilir)
        def to_bool(val, default):
            if isinstance(val, bool):
                return val
            if isinstance(val, str):
                return val.lower() in ('true', '1', 'yes')
            return default

        settings_obj.theme = request.data.get('theme', settings_obj.theme)
        settings_obj.study_reminders = to_bool(request.data.get('study_reminders'), settings_obj.study_reminders)
        settings_obj.quiz_notifications = to_bool(request.data.get('quiz_notifications'), settings_obj.quiz_notifications)
        settings_obj.auto_card_transition = to_bool(request.data.get('auto_card_transition'), settings_obj.auto_card_transition)
        settings_obj.shuffle_cards = to_bool(request.data.get('shuffle_cards'), settings_obj.shuffle_cards)
        settings_obj.sound_effects = to_bool(request.data.get('sound_effects'), settings_obj.sound_effects)
        settings_obj.pronunciations = to_bool(request.data.get('pronunciations'), settings_obj.pronunciations)

        settings_obj.save()

        return Response({'message': 'Ayarlarınız başarıyla güncellendi.'}, status=status.HTTP_200_OK)
    
class PasswordResetRequestAPIView(APIView):
    permission_classes = []

    def post(self, request):
        email = request.data.get('email')
        if not email:
            return Response({"error": "E-posta adresi gereklidir."}, status=status.HTTP_400_BAD_REQUEST)

        try:
            user = User.objects.get(email=email)
            uid = urlsafe_base64_encode(force_bytes(user.pk))
            token = default_token_generator.make_token(user)
            
            base_url = os.getenv('SITE_URL', request.build_absolute_uri('/').rstrip('/'))
            reset_link = f"{base_url}/users/password-reset/confirm/{uid}/{token}/"

            html_message = render_to_string(
                'password/password_reset_email.html', 
                {
                    'reset_url': reset_link, 
                    'user': user,
                    'uid': uid,        
                    'uidb64': uid,     
                    'token': token,
                    'protocol': request.scheme, 
                    'domain': request.get_host()
                }
            )

            send_mail(
                subject="WordSpark - Şifre Sıfırlama Talebi",
                message=f"Merhaba,\n\nŞifrenizi sıfırlamak için aşağıdaki bağlantıya tıklayın:\n{reset_link}",
                from_email=None,
                recipient_list=[user.email],
                html_message=html_message, 
                fail_silently=False,
            )
        except User.DoesNotExist:
            pass

        return Response({"message": "Şifre sıfırlama bağlantısı gönderildi."}, status=status.HTTP_200_OK)
    
    
class ChangePasswordAPIView(APIView):
    permission_classes = [IsAuthenticated]

    def post(self, request):
        user = request.user
        old_password = request.data.get('old_password')
        new_password = request.data.get('new_password')

        if not user.check_password(old_password):
            return Response({"error": "Mevcut şifreniz yanlış."}, status=status.HTTP_400_BAD_REQUEST)

        if not new_password or len(new_password) < 6:
            return Response({"error": "Yeni şifre en az 6 karakter olmalıdır."}, status=status.HTTP_400_BAD_REQUEST)

        user.set_password(new_password)
        user.save()
        
        html_message = render_to_string(
            'password/api_password_success.html', 
            {'username': user.get_username()}    
        )

        send_mail(
            subject="WordSpark - Şifreniz Değiştirildi",
            message=f"Merhaba {user.get_username()},\n\nHesabınızın şifresi başarıyla değiştirildi. Eğer bu işlemi siz yapmadıysanız lütfen hesabınızı kontrol edin.", 
            from_email=None,
            recipient_list=[user.email],
            html_message=html_message, 
            fail_silently=False,
        )
        
        return Response({"message": "Şifreniz başarıyla güncellendi."}, status=status.HTTP_200_OK)