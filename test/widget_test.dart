import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokemon_technical_test/main.dart';

void main() {
  testWidgets('shows Pokemon names and detail URLs from results', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(repository: _FakePokemonRepository()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Name: Bulbasaur'), findsOneWidget);
    expect(
      find.textContaining('Detail URL: https://pokeapi.co/api/v2/pokemon/1/'),
      findsOneWidget,
    );
    expect(find.textContaining('Name: Charmander'), findsOneWidget);
  });

  testWidgets('filters loaded Pokemon by search query', (tester) async {
    await tester.pumpWidget(MyApp(repository: _FakePokemonRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(EditableText), 'char');
    await tester.pumpAndSettle();

    expect(find.textContaining('Name: Charmander'), findsOneWidget);
    expect(find.textContaining('Name: Bulbasaur'), findsNothing);
  });
}

class _FakePokemonRepository implements PokemonRepository {
  @override
  Future<PokemonPage> fetchPokemonPage({
    required int limit,
    required int offset,
  }) async {
    return const PokemonPage(
      nextUrl: null,
      pokemon: [
        PokemonSummary(
          name: 'bulbasaur',
          url: 'https://pokeapi.co/api/v2/pokemon/1/',
        ),
        PokemonSummary(
          name: 'charmander',
          url: 'https://pokeapi.co/api/v2/pokemon/4/',
        ),
      ],
    );
  }

  @override
  Future<PokemonDetail> fetchPokemonDetail(String detailUrl) async {
    return const PokemonDetail(
      id: 1,
      name: 'bulbasaur',
      height: 7,
      weight: 69,
      types: ['grass', 'poison'],
      imageUrl: '',
    );
  }
}
