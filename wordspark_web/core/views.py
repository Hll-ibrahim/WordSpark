import secrets
from datetime import timedelta

from django.contrib import messages
from django.contrib.auth.views import LoginView, LogoutView
from django.core.mail import send_mail
from django.shortcuts import redirect
from django.utils import timezone
from django.views import View
from django.views.generic import CreateView, FormView
from django.urls import reverse_lazy
from django.contrib.auth.decorators import login_required
from django.shortcuts import render

from .forms import (
    EmailVerificationForm,
    LoginForm,
    RegisterForm,
)
from .models import EmailVerification, User


@login_required
def dashboard_view(request):
    return render(request, 'dashboard.html')


class RegisterView(CreateView):

    form_class = RegisterForm
    template_name = 'register.html'

    def dispatch(self, request, *args, **kwargs):
        if request.user.is_authenticated:
            return redirect('login')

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

        send_mail(
            subject='WordSpark Email Verification',
            message=(
                f'Your WordSpark verification code is: {code}\n\n'
                'This code is valid for 5 minutes.'
            ),
            from_email=None,
            recipient_list=[user.email],
            fail_silently=False,
        )

        messages.success(
            self.request,
            'A verification code has been sent to your email.'
        )

        return redirect('verify_email')


class UserLoginView(LoginView):

    template_name = 'login.html'
    authentication_form = LoginForm
    redirect_authenticated_user = True


class VerifyEmailView(FormView):

    form_class = EmailVerificationForm
    template_name = 'verify_email.html'

    def dispatch(self, request, *args, **kwargs):
        if not request.session.get('verification_user_id'):
            return redirect('register')

        return super().dispatch(request, *args, **kwargs)

    def form_valid(self, form):

        user_id = self.request.session.get(
            'verification_user_id'
        )

        code = form.cleaned_data['code']

        verification = (
            EmailVerification.objects
            .filter(
                user_id=user_id,
                code=code,
                verified_at__isnull=True,
                expires_at__gt=timezone.now()
            )
            .select_related('user')
            .first()
        )

        if verification is None:
            form.add_error(
                'code',
                'Invalid or expired verification code.'
            )
            return self.form_invalid(form)

        user = verification.user

        user.is_active = True
        user.save(update_fields=['is_active'])

        verification.verified_at = timezone.now()
        verification.save(update_fields=['verified_at'])

        self.request.session.pop(
            'verification_user_id',
            None
        )

        messages.success(
            self.request,
            'Your email has been verified successfully.'
        )

        return redirect('login')


class ResendVerificationCodeView(View):

    def post(self, request, *args, **kwargs):

        user_id = request.session.get(
            'verification_user_id'
        )

        if not user_id:
            return redirect('register')

        user = User.objects.filter(
            id=user_id,
            is_active=False
        ).first()

        if user is None:
            request.session.pop(
                'verification_user_id',
                None
            )
            return redirect('register')

        now = timezone.now()

        EmailVerification.objects.filter(
            user=user,
            verified_at__isnull=True
        ).update(
            expires_at=now
        )

        code = f"{secrets.randbelow(1_000_000):06d}"

        EmailVerification.objects.create(
            user=user,
            code=code,
            expires_at=now + timedelta(minutes=5)
        )

        send_mail(
            subject='WordSpark Email Verification',
            message=(
                f'Your new WordSpark verification code is: {code}\n\n'
                'This code is valid for 5 minutes.'
            ),
            from_email=None,
            recipient_list=[user.email],
            fail_silently=False,
        )

        messages.success(
            request,
            'A new verification code has been sent.'
        )

        return redirect('verify_email')


class UserLogoutView(LogoutView):
    next_page = reverse_lazy('login')