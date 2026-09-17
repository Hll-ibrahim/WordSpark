from rest_framework import serializers

from card.models import Category, Deck, Card, QuizQuestion, Quiz

from activity.models import FavoriteDeck, FavoriteCard


class CategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = [
            'id',
            'name',
            'icon_name',
        ]


class CardSerializer(serializers.ModelSerializer):
    is_favorited = serializers.BooleanField(read_only=True)

    class Meta:
        model = Card
        fields = [
            'id',
            'deck',
            'front',
            'back',
            'example_sentence',
            'tag',
            'created_at',
            'is_favorited',
        ]
        read_only_fields = [
            'created_at',
            'is_favorited',
        ]
class CardSummarySerializer(serializers.ModelSerializer):
    class Meta:
        model = Card
        fields = [
            'id',
            'front',
            'back',
        ]


class PreviewCardSerializer(serializers.ModelSerializer):
    class Meta:
        model = Card
        fields = [
            'id',
            'front',
            'back',
        ]
        

class DeckListSerializer(serializers.ModelSerializer):
    category = serializers.PrimaryKeyRelatedField(
        queryset=Category.objects.all()
    )
    card_count = serializers.IntegerField(read_only=True)
    is_favorited = serializers.BooleanField(read_only=True)
    is_owner = serializers.SerializerMethodField()
    
    class Meta:
        model = Deck
        fields = [
            'id',
            'title',
            'description',
            'category',
            'difficulty_level',
            'visibility',
            'creator',
            'created_at',
            'updated_at',
            'card_count',
            'is_owner',
            'is_favorited',
        ]
        read_only_fields = [
            'creator',
            'created_at',
            'updated_at',
            'is_owner',
            'card_count',
            'is_favorited',
        ]
    def get_is_owner(self, obj):
        return obj.creator_id == self.context['request'].user.id

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        representation['category'] = CategorySerializer(
            instance.category
        ).data
        return representation
    

class DeckDetailSerializer(serializers.ModelSerializer):
    category = serializers.PrimaryKeyRelatedField(
        queryset=Category.objects.all()
    )
    card_count = serializers.IntegerField(read_only=True)
    is_favorited = serializers.BooleanField(read_only=True)
    creator_name = serializers.SerializerMethodField()
    estimated_time = serializers.SerializerMethodField()
    cards = serializers.SerializerMethodField()
    is_owner = serializers.SerializerMethodField()

    class Meta:
        model = Deck
        fields = [
            'id',
            'title',
            'description',
            'category',
            'difficulty_level',
            'visibility',
            'creator',
            'creator_name',
            'created_at',
            'updated_at',
            'card_count',
            'is_favorited',
            'estimated_time',
            'cards',
            'is_owner',
        ]
        read_only_fields = [
            'creator',
            'creator_name',
            'created_at',
            'updated_at',
            'card_count',
            'is_favorited',
            'is_owner',
            'estimated_time',
            'cards',
        ]
    def get_is_owner(self, obj):
        return obj.creator_id == self.context['request'].user.id

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        representation['category'] = CategorySerializer(
            instance.category
        ).data
        return representation

    def get_creator_name(self, obj):
        if obj.creator:
            return obj.creator.first_name or obj.creator.username

        return None

    def get_estimated_time(self, obj):
        card_count = getattr(obj, 'card_count', 0)
        return round(card_count * 0.5)

    def get_cards(self, obj):
        cards = obj.cards.all()[:3]
        return PreviewCardSerializer(
            cards,
            many=True
        ).data
    

class FavoriteDeckSerializer(serializers.ModelSerializer):
    class Meta:
        model = FavoriteDeck
        fields = [
            'id',
            'user',
            'deck',
        ]
        read_only_fields = [
            'user',
        ]
        
class QuizQuestionSerializer(serializers.ModelSerializer):
    class Meta:
        model = QuizQuestion
        fields = [
            'id',
            'question_text',
            'options',
        ]


class QuizSerializer(serializers.ModelSerializer):
    questions = QuizQuestionSerializer(many=True, read_only=True)

    class Meta:
        model = Quiz
        fields = [
            'id',
            'deck',
            'total_questions',
            'created_at',
            'completed_at',
            'questions',
        ]
        read_only_fields = [
            'id',
            'total_questions',
            'created_at',
            'completed_at',
            'questions',
        ]       
        
    
class FavoriteDeckListSerializer(serializers.ModelSerializer):
    deck_id = serializers.IntegerField(source='deck.id', read_only=True)
    title = serializers.CharField(source='deck.title', read_only=True)
    difficulty_level = serializers.CharField(
        source='deck.difficulty_level',
        read_only=True
    )
    card_count = serializers.IntegerField(read_only=True)

    class Meta:
        model = FavoriteDeck
        fields = [
            'id',
            'deck_id',
            'title',
            'difficulty_level',
            'card_count',
        ]
        
class FavoriteCardListSerializer(serializers.ModelSerializer):
    card_id = serializers.IntegerField(source='card.id', read_only=True)
    front = serializers.CharField(source='card.front', read_only=True)
    back = serializers.CharField(source='card.back', read_only=True)
    deck_name = serializers.CharField(
        source='card.deck.title',
        read_only=True
    )

    class Meta:
        model = FavoriteCard
        fields = [
            'id',
            'card_id',
            'front',
            'back',
            'deck_name',
        ]
        
class FavoriteCardSerializer(serializers.ModelSerializer):
    class Meta:
        model = FavoriteCard
        fields = [
            'id',
            'user',
            'card',
        ]
        read_only_fields = [
            'user',
        ]
