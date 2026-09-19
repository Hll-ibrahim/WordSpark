from django.urls import path
from . import views
from django.urls import path, reverse_lazy
from .views import (
    admin_dashboard_view,
    admin_users_view,
    admin_decks_view,
    admin_deck_detail_view,
    admin_user_edit_view,
    admin_user_delete_view,
    admin_deck_edit_view,
    admin_deck_delete_view,
    admin_card_edit_view,
    admin_card_delete_view,
)
app_name='admin_panel'

urlpatterns = [ 
    path('', admin_dashboard_view, name='admin_dashboard'),
    path('users/', admin_users_view, name='admin_users'),
    path('decks/', admin_decks_view, name='admin_decks'),
    path('decks/<int:pk>/', admin_deck_detail_view, name='admin_deck_detail'),
    path('users/<int:pk>/edit/', admin_user_edit_view, name='admin_user_edit'),
    path('users/<int:pk>/delete/', admin_user_delete_view, name='admin_user_delete'),
    path('decks/<int:pk>/edit/', admin_deck_edit_view, name='admin_deck_edit'),
    path('decks/<int:pk>/delete/', admin_deck_delete_view, name='admin_deck_delete'),
    path('cards/<int:pk>/edit/',admin_card_edit_view,name='admin_card_edit'),
    path('cards/<int:pk>/delete/',admin_card_delete_view,name='admin_card_delete'),

]