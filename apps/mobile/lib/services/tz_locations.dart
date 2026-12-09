/// Zanzibar-first launch coverage.
/// The complete Zanzibar administrative hierarchy has five regions and
/// eleven districts. Users enter their own shehia, village or neighbourhood
/// because locality names should not be restricted to a partial static list.
const Map<String, List<String>> kZanzibarLocations = {
  'Mjini Magharibi': ['Mjini', 'Magharibi A', 'Magharibi B'],
  'Kaskazini Unguja': ['Kaskazini A', 'Kaskazini B'],
  'Kusini Unguja': ['Kati', 'Kusini'],
  'Kaskazini Pemba': ['Micheweni', 'Wete'],
  'Kusini Pemba': ['Chake Chake', 'Mkoani'],
};

/// Mainland expansion is intentionally not enabled in the launch selector.
/// Build and verify the full mainland administrative dataset before phase 2.
const List<String> kTanzaniaMainlandExpansionRegions = [
  'Arusha',
  'Dar es Salaam',
  'Dodoma',
  'Geita',
  'Iringa',
  'Kagera',
  'Katavi',
  'Kigoma',
  'Kilimanjaro',
  'Lindi',
  'Manyara',
  'Mara',
  'Mbeya',
  'Morogoro',
  'Mtwara',
  'Mwanza',
  'Njombe',
  'Pwani',
  'Rukwa',
  'Ruvuma',
  'Shinyanga',
  'Simiyu',
  'Singida',
  'Songwe',
  'Tabora',
  'Tanga',
];
