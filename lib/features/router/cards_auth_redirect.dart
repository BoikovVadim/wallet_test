const String _onboardingPath = '/onboarding';
const String _cardsPath = '/cards';
const String _nextQueryParam = 'next';

bool _isCardsPath(String path) {
  return path == _cardsPath || path.startsWith('$_cardsPath/');
}

/// Чистая функция redirect для секции /cards.
///
/// Не авторизован и заходит в /cards(/...) -> отправляем на /onboarding
/// с закодированным исходным адресом в query-параметре next, чтобы после
/// входа вернуть пользователя туда, откуда он пришёл.
///
/// Авторизован и находится на /onboarding -> возвращаем next, только если
/// он безопасный относительный путь внутри /cards; иначе -> /cards.
///
/// Не авторизован и уже на /onboarding -> null (иначе будет redirect loop).
String? cardsAuthRedirect(Uri uri, bool isAuthed) {
  final path = uri.path;

  if (!isAuthed) {
    if (_isCardsPath(path)) {
      final encodedNext = Uri.encodeComponent(uri.toString());
      return '$_onboardingPath?$_nextQueryParam=$encodedNext';
    }

    return null;
  }

  if (path == _onboardingPath) {
    final next = uri.queryParameters[_nextQueryParam];

    if (next == null || next.isEmpty) {
      return _cardsPath;
    }

    final safeNext = _safeCardsRedirect(next);

    return safeNext ?? _cardsPath;
  }

  return null;
}

String? _safeCardsRedirect(String next) {
  final Uri nextUri;

  try {
    nextUri = Uri.parse(next);
  } on FormatException {
    return null;
  }

  final isExternal = nextUri.hasScheme || nextUri.hasAuthority;

  if (isExternal || !_isCardsPath(nextUri.path)) {
    return null;
  }

  return next;
}
