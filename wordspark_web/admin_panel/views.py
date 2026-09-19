from django.shortcuts import render, get_object_or_404, redirect
from django.contrib import messages
from django.contrib.auth.decorators import user_passes_test
from django.contrib.auth import get_user_model

from django.db.models import Count

from card.models import Category, Deck, Card
from users.models import ROLE_CHOICES

User = get_user_model()


def superuser_required(view_func):
    return user_passes_test(
        lambda user: user.is_authenticated and user.is_superuser
    )(view_func)

@superuser_required
def admin_dashboard_view(request):
    recent_users = User.objects.order_by('-date_joined')[:5]
    recent_decks = Deck.objects.select_related('creator').order_by('-created_at')[:5]

    recent_actions = []

    for user in recent_users:
        recent_actions.append({
            'type': 'user',
            'title': 'Yeni kullanıcı kaydı',
            'description': f'{user.username} kayıt oldu',
            'date': user.date_joined,
        })

    for deck in recent_decks:
        creator_name = (
            deck.creator.username
            if deck.creator
            else 'Silinmiş kullanıcı'
        )

        recent_actions.append({
            'type': 'deck',
            'title': 'Yeni deste oluşturuldu',
            'description': f'{deck.title} • {creator_name}',
            'date': deck.created_at,
        })

    recent_actions.sort(
        key=lambda action: action['date'],
        reverse=True
    )

    context = {
        'user_count': User.objects.count(),
        'deck_count': Deck.objects.count(),
        'card_count': Card.objects.count(),
        'recent_actions': recent_actions[:5],
    }

    return render(request, 'admin_panel/dashboard.html', context)

@superuser_required
def admin_users_view(request):
    users = User.objects.all().order_by('-date_joined')

    return render(
        request,
        'admin_panel/users.html',
        {
            'users': users,
            'role_choices': ROLE_CHOICES,
        }
    )
    
@superuser_required
def admin_user_edit_view(request, pk):
    user = get_object_or_404(User, pk=pk)

    if request.method == 'POST':
        username = request.POST.get('username', '').strip()
        first_name = request.POST.get('first_name', '').strip()
        last_name = request.POST.get('last_name', '').strip()
        email = request.POST.get('email', '').strip()
        role = request.POST.get('role', 'student')
        is_active = request.POST.get('is_active') == 'on'

        if not username or not email:
            messages.error(request, 'Kullanıcı adı ve e-posta zorunludur.')
        elif User.objects.filter(username=username).exclude(pk=user.pk).exists():
            messages.error(request, 'Bu kullanıcı adı zaten kullanılıyor.')
        elif User.objects.filter(email=email).exclude(pk=user.pk).exists():
            messages.error(request, 'Bu e-posta adresi zaten kullanılıyor.')
        elif role not in dict(ROLE_CHOICES):
            messages.error(request, 'Geçersiz rol seçildi.')
        else:
            user.username = username
            user.first_name = first_name
            user.last_name = last_name
            user.email = email
            user.role = role
            user.is_active = is_active
            user.save()

            messages.success(
                request,
                f'{user.username} kullanıcısının bilgileri güncellendi.'
            )

            return redirect('admin_panel:admin_users')

    users = User.objects.all().order_by('-date_joined')

    return render(
        request,
        'admin_panel/users.html',
        {
            'users': users,
            'edit_user': user,
            'role_choices': ROLE_CHOICES,
        }
    )

@superuser_required
def admin_user_delete_view(request, pk):
    user = get_object_or_404(User, pk=pk)

    if request.method == 'POST':
        if user.pk == request.user.pk:
            messages.error(request, 'Kendi admin hesabınızı silemezsiniz.')
        else:
            username = user.username
            user.delete()

            messages.success(
                request,
                f'{username} kullanıcısı silindi.'
            )

    return redirect('admin_panel:admin_users')

@superuser_required
def admin_decks_view(request):
    decks = Deck.objects.select_related(
        'creator',
        'category'
    ).annotate(
        card_count=Count('cards')
    )

    return render(
        request,
        'admin_panel/decks.html',
        {'decks': decks}
    )

@superuser_required
def admin_deck_detail_view(request, pk):
    deck = Deck.objects.select_related(
        'creator',
        'category'
    ).get(pk=pk)

    cards = deck.cards.all().order_by('id')

    return render(
        request,
        'admin_panel/deck_detail.html',
        {
            'deck': deck,
            'cards': cards,
        }
    )

@superuser_required
def admin_deck_edit_view(request, pk):
    deck = get_object_or_404(Deck, pk=pk)

    if request.method == 'POST':
        title = request.POST.get('title', '').strip()
        description = request.POST.get('description', '').strip()
        difficulty_level = request.POST.get('difficulty_level', '')
        visibility = request.POST.get('visibility', '')
        is_active = request.POST.get('is_active') == 'on'
        category_id = request.POST.get('category')

        valid_difficulties = dict(Deck.DIFFICULTY_CHOICES)
        valid_visibilities = dict(Deck.VISIBILITY_CHOICES)

        if not title:
            messages.error(request, 'Deste adı boş bırakılamaz.')
        elif not category_id:
            messages.error(request, 'Kategori seçilmelidir.')
        elif difficulty_level not in valid_difficulties:
            messages.error(request, 'Geçersiz seviye seçildi.')
        elif visibility not in valid_visibilities:
            messages.error(request, 'Geçersiz görünürlük seçildi.')
        else:
            category = get_object_or_404(Category, pk=category_id)

            deck.title = title
            deck.description = description
            deck.category = category
            deck.difficulty_level = difficulty_level
            deck.visibility = visibility
            deck.is_active = is_active
            deck.save()

            messages.success(
                request,
                f'"{deck.title}" destesi güncellendi.'
            )

            return redirect('admin_panel:admin_decks')

    decks = Deck.objects.select_related(
        'creator',
        'category'
    ).annotate(
        card_count=Count('cards')
    )

    return render(
    request,
    'admin_panel/decks.html',
    {
        'decks': decks,
        'edit_deck': deck,
        'categories': Category.objects.all().order_by('name'),
        'difficulty_choices': Deck.DIFFICULTY_CHOICES,
        'visibility_choices': Deck.VISIBILITY_CHOICES,
    }
)

@superuser_required
def admin_deck_delete_view(request, pk):
    deck = get_object_or_404(Deck, pk=pk)

    if request.method == 'POST':
        title = deck.title
        deck.delete()

        messages.success(
            request,
            f'"{title}" destesi silindi.'
        )

    return redirect('admin_panel:admin_decks')


@superuser_required
def admin_card_edit_view(request, pk):
    card = get_object_or_404(
        Card.objects.select_related('deck'),
        pk=pk
    )

    if request.method == 'POST':
        front = request.POST.get('front', '').strip()
        back = request.POST.get('back', '').strip()
        example_sentence = request.POST.get('example_sentence', '').strip()
        tag = request.POST.get('tag', '').strip()

        if not front or not back:
            messages.error(
                request,
                'Ön yüz ve arka yüz boş bırakılamaz.'
            )
        else:
            card.front = front
            card.back = back
            card.example_sentence = example_sentence
            card.tag = tag
            card.save()

            messages.success(
                request,
                f'"{card.front}" kartı güncellendi.'
            )

            return redirect(
                'admin_panel:admin_deck_detail',
                pk=card.deck_id
            )

    deck = card.deck
    cards = deck.cards.all().order_by('id')

    return render(
        request,
        'admin_panel/deck_detail.html',
        {
            'deck': deck,
            'cards': cards,
            'edit_card': card,
        }
    )

@superuser_required
def admin_card_delete_view(request, pk):
    card = get_object_or_404(
        Card.objects.select_related('deck'),
        pk=pk
    )

    deck_id = card.deck_id

    if request.method == 'POST':
        front = card.front
        card.delete()

        messages.success(
            request,
            f'"{front}" kartı silindi.'
        )

    return redirect(
        'admin_panel:admin_deck_detail',
        pk=deck_id
    )
