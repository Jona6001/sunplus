import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunplus/app.dart';
import 'package:sunplus/core/storage/shared_prefs_provider.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/domain/movies_repository.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';
import 'package:sunplus/features/reviews/domain/review.dart';

/// Repositorio falso: la app se prueba sin red ni backend.
class FakeMoviesRepository implements MoviesRepository {
  static const movies = [
    Movie(id: 1, title: 'Película Uno', overview: 'Sinopsis uno', voteAverage: 8.1),
    Movie(id: 2, title: 'Película Dos', voteAverage: 7.3),
  ];

  @override
  Future<Paged<Movie>> fetch(MovieQuery query, {int page = 1}) async =>
      const Paged(page: 1, totalPages: 1, totalResults: 2, results: movies);

  @override
  Future<MovieDetail> getDetail(int id) async => MovieDetail(movie: movies.firstWhere((m) => m.id == id));

  @override
  Future<List<Genre>> getGenres() async => const [Genre(id: 28, name: 'Acción')];

  @override
  Future<List<Movie>> getStreamableMovies() async => const [Movie(id: 10378, title: 'Big Buck Bunny')];

  @override
  Future<ReviewPage> getReviews(int movieId, {int page = 1}) async => ReviewPage(
    reviews: [
      Review(
        id: 'r1',
        source: ReviewSource.tmdb,
        movieId: movieId,
        authorName: 'Crítica de prueba',
        content: 'Muy buena película.',
        createdAt: DateTime(2026, 11, 1),
        rating: 4,
      ),
    ],
    totalResults: 1,
    language: 'en-US',
  );
}

Future<void> pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        moviesRepositoryProvider.overrideWithValue(FakeMoviesRepository()),
      ],
      child: const SunPlusApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('el inicio muestra el destacado y las secciones', (tester) async {
    await pumpApp(tester);

    expect(find.text('EN TENDENCIA'), findsOneWidget);
    expect(find.text('Películas completas'), findsOneWidget);
    expect(find.text('Big Buck Bunny'), findsOneWidget);
    expect(find.text('Película Uno'), findsWidgets);
    expect(find.text('Inicio'), findsOneWidget);
  });

  testWidgets('tocar un póster abre el detalle', (tester) async {
    await pumpApp(tester);

    final poster = find.text('Película Dos').first;
    await tester.ensureVisible(poster);
    await tester.pumpAndSettle();
    await tester.tap(poster);
    await tester.pumpAndSettle();

    expect(find.text('Sinopsis'), findsOneWidget);
    expect(find.text('No hay tráiler disponible para esta película.'), findsOneWidget);
    // Está "En cines" (el repositorio falso la devuelve en esa lista).
    expect(find.text('Comprar boletos'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Crítica de prueba'), 300);
    expect(find.text('Reseñas'), findsOneWidget);
    expect(find.text('De la comunidad de TMDB (en inglés)'), findsOneWidget);
    expect(find.text('Escribir reseña'), findsOneWidget);
  });

  testWidgets('cartelera → funciones de una película', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Cartelera'));
    await tester.pumpAndSettle();
    expect(find.text('Dulcería'), findsOneWidget);
    expect(find.text('Elige una película para ver horarios'), findsOneWidget);

    await tester.tap(find.text('Película Uno').first);
    await tester.pumpAndSettle();
    expect(find.text('Funciones'), findsOneWidget);
    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Mañana'), findsOneWidget);
  });

  testWidgets('dulcería: agregar productos actualiza el carrito', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Cartelera'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dulcería'));
    await tester.pumpAndSettle();

    expect(find.text('Combo Sol'), findsOneWidget);
    expect(find.text('Tu dulcería está vacía'), findsOneWidget);

    await tester.tap(find.text('Agregar').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Uno más'));
    await tester.pumpAndSettle();

    expect(find.text(r'2 productos · $398'), findsOneWidget);

    await tester.tap(find.text('Ver carrito'));
    await tester.pumpAndSettle();
    expect(find.text('Tu compra'), findsOneWidget);
    expect(find.text(r'Total $398'), findsOneWidget);
    expect(find.textContaining('Pago simulado'), findsWidgets);
  });

  testWidgets('el perfil muestra el score del espectador', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Tu score de espectador'), findsOneWidget);
    expect(find.text('Espectador'), findsOneWidget);
    expect(find.text('Mis boletos'), findsOneWidget);
  });

  testWidgets('login valida el formulario y avisa que Supabase está pendiente', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Invitado'), findsOneWidget);

    // En perfil es un FilledButton.icon (subclase), así que se busca por texto.
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Inicia sesión'), findsOneWidget);

    // Formulario vacío → errores de validación.
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa tu correo'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Correo electrónico'), 'yo@uni.mx');
    await tester.enterText(find.widgetWithText(TextFormField, 'Contraseña'), 'secreto123');
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Supabase'), findsOneWidget);
  });

  testWidgets('el historial vacío muestra su estado vacío', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('Aún no has visto nada'), findsOneWidget);
  });
}
