from rest_framework.permissions import BasePermission


class IsOwnerOrReadOnly(BasePermission):
    """
    Users can modify or delete objects they own.
    Other users can only read them.
    """

    def has_object_permission(self, request, view, obj):
        if request.method in ['GET', 'HEAD', 'OPTIONS']:
            return True

        return obj.creator == request.user


class IsDeckOwner(BasePermission):
    """
    Users can modify or delete cards that belong to their own decks.
    """

    def has_object_permission(self, request, view, obj):
        if request.method in ['GET', 'HEAD', 'OPTIONS']:
            return True

        return obj.deck.creator == request.user