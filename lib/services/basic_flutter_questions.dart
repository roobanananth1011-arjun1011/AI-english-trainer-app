import '../data/models/resume_models.dart';
import 'senior_flutter_questions.dart';

/// Complete **Basic (0–2 yrs) Flutter & Dart** foundation question pack covering
/// core Dart language, OOP, collections, null safety, async/streams, Flutter
/// widgets, layouts, forms, navigation, local storage, JSON, and debugging.
class BasicFlutterQuestions {
  const BasicFlutterQuestions._();

  static void populate({
    required AddResumeQuestion addQ,
    required String Function(int) pj,
    required bool isFlutter,
  }) {
    if (!isFlutter) return;

    // -------------------------------------------------------------------------
    // 1. FLUTTER & DART FUNDAMENTALS (Basic)
    // -------------------------------------------------------------------------
    final basicsFund = <(String, String, String, String, String, String)>[
      ('Flutter Intro', 'What is Flutter, and why do teams pick it over maintaining separate Android and iOS codebases?', 'Flutter', 'Shared Dart codebase, custom rendering engine, hot reload, native access.', 'ஒரே Dart code மூலம் Android, iOS, Web, Desktop உருவாக்கலாம்.', 'Flutter is Google’s cross-platform UI toolkit powered by Dart. It renders consistent UI from a single codebase with hot reload while still calling native APIs via plugins or platform channels.'),
      ('main vs runApp', 'What is the difference between `main()` and `runApp()` in Flutter?', 'runApp', 'Dart entry point vs attaching root widget to the framework.', 'main() என்பது Dart தொடக்கம்; runApp() முதல் widget-ஐ திரையில் ஏற்றும்.', '`main()` is the entry point where every Dart program starts. `runApp(widget)` inflates the supplied root widget and attaches it to Flutter’s rendering pipeline.'),
      ('Widgets', 'What does "Everything is a Widget" mean, and compare `StatelessWidget` vs `StatefulWidget`.', 'Widget', 'Immutable UI config; Stateless has no mutable state, Stateful owns a `State` object.', 'Stateless மாற்றமில்லாத UI; Stateful உள்ளே setState() மூலம் மாறும் தரவை வைத்திருக்கும்.', 'Widgets are immutable blueprints describing UI. `StatelessWidget` rebuilds only when parent inputs or inherited data change; `StatefulWidget` pairs with a mutable `State` object that calls `setState()`.'),
      ('State Lifecycle', 'Walk through the exact `StatefulWidget` lifecycle from `createState` to `dispose`.', 'lifecycle', 'createState → initState → didChangeDependencies → build → didUpdateWidget → dispose.', 'initState-இல் தொடங்கு, build-இல் வரை, dispose-இல் controller/stream மூடு.', 'Initialize controllers/one-time calls in `initState`, read inherited themes/locales in `didChangeDependencies`, react to new widget props in `didUpdateWidget`, keep `build` pure, and clean up controllers/timers/listeners in `dispose`.'),
      ('var/final/const', 'Compare `var`, `dynamic`, `Object?`, `final`, and `const` in Dart.', 'Dart types', 'Type inference vs opt-out typing vs runtime single-assign vs compile-time constant.', 'var வகை தானாகக் கணிக்கும்; final runtime-இல் ஒருமுறை; const compile-time நிலையானது.', '`var` locks the inferred type at compile time; `dynamic` disables static checks; `Object?` is the safe nullable base type; `final` is assigned once at runtime; `const` is fixed at compile time and canonicalized.'),
      ('OOP & Mixins', 'Compare `extends`, `implements`, `abstract class`, and `mixin` in Dart.', 'OOP', 'Single inheritance vs interface contract vs reusable horizontal behavior.', 'extends = ஒரு parent; implements = contract; mixin = பல class-இல் பகிரும் code.', 'Use `extends` to inherit implementation (single inheritance), `implements` to fulfill a contract overriding every member, `abstract class` for shared base/interfaces, and `mixin` (`with`) to reuse behavior across unrelated classes.'),
      ('Constructors', 'Explain default, named, redirecting, `const`, and `factory` constructors in Dart.', 'constructors', 'Multiple ways to instantiate; `factory` can return cached instances or subtypes.', 'factory constructor பழைய instance அல்லது subclass-ஐ திருப்பித் தர முடியும்.', 'Named constructors clarify intent (`User.guest()`); redirecting delegates (`this.internal()`); `const` creates canonical compile-time objects; `factory` can validate, cache, or return subtypes (like `fromJson`).'),
      ('Collections', 'Compare `List`, `Set`, and `Map` in Dart—plus spread (`...`), collection `if`, and collection `for`.', 'collections', 'Ordered duplicates vs unique items vs key-value lookup.', 'List வரிசை, Set தனித்துவம், Map key-value; spread/if/for UI-இல் மிகவும் எளிது.', '`List` is ordered and allows duplicates; `Set` guarantees unique elements with O(1) lookup; `Map` stores key-value pairs. Spread (`...`), `if`, and `for` keep widget lists clean and declarative.'),
      ('Null Safety', 'Explain all 6 Dart null-safety tools: `?`, `!`, `??`, `??=`, `?.`, and `late`.', 'null safety', 'Safe fallback (`??`), conditional access (`?.`), avoid risky `!`.', '?? மற்றும் ?. பாதுகாப்பானவை; ! மற்றும் late தவறினால் crash ஆகலாம்.', '`?` marks nullable; `?.` accesses safely; `??` supplies default; `??=` assigns only if null; `!` asserts non-null (risky crash if wrong!); `late` defers initialization to runtime.'),
      ('Extensions & Enums', 'What are Dart extension methods and enhanced enums? Give one practical UI example.', 'Dart', 'Add helper methods without subclassing; enums can carry fields/methods.', 'enhanced enum மூலம் status label/color-ஐ ஒரே இடத்தில் சுத்தமாக வைக்கலாம்.', 'Extensions add readable helpers (e.g., `context.theme`, `str.isBlank`) without modifying source classes. Enhanced enums hold fields like color, label, and server code right beside each enum value.'),
      ('Future vs Stream', 'Compare `Future`, `Stream`, single-subscription vs broadcast `Stream`, and `async*` / `yield`.', 'async', 'One async value vs many over time; broadcast allows multiple listeners.', 'ஒரு முடிவுக்கு Future; தொடர்ச்சியான தரவுக்கு Stream; பல listener-க்கு broadcast.', '`Future` completes once with a value or error. `Stream` emits zero or more events over time. Single-subscription streams allow one listener; `.asBroadcastStream()` supports multiple listeners.'),
      ('Exceptions', 'How do `on SpecificException`, `catch (e, st)`, `finally`, and `rethrow` work in Dart?', 'exceptions', '`rethrow` preserves original stack trace; `throw e` overwrites it!', 'rethrow அசல் stack trace-ஐப் பாதுகாக்கும்; finally எப்போதும் ஓடும்.', 'Use `on` to match typed exceptions cleanly, `catch (e, st)` to capture stack traces, `finally` for cleanup, and `rethrow` (never `throw e`) so debugging preserves the original line number.'),
      ('Layout Rules', 'Explain `Expanded` vs `Flexible`, `MainAxisAlignment` vs `CrossAxisAlignment`, and `SizedBox` vs `Container`.', 'layout', 'Expanded forces fill (`FlexFit.tight`); Flexible wraps up to max (`loose`).', 'Expanded மீத இடத்தை நிரப்பும்; Flexible தேவைப்படும் அளவு மட்டுமே எடுக்கும்.', '`Expanded` forces a child to fill remaining space; `Flexible` lets it stay smaller. In `Row` main axis is horizontal (vertical in `Column`). Prefer lightweight `SizedBox` for spacing instead of `Container`.'),
      ('ListView Basics', 'Compare `SingleChildScrollView + Column`, `ListView`, and `ListView.builder`.', 'ListView', 'Builder builds ONLY visible rows lazily—vital for long lists.', 'நீண்ட பட்டியலுக்கு ListView.builder பயன்படுத்தினால் மட்டுமே வேகமாக இருக்கும்.', '`Column` in `SingleChildScrollView` and plain `ListView(children:)` build every item upfront, hurting memory. `ListView.builder` lazily instantiates only items near the viewport.'),
      ('Stack & Wrap', 'When do you choose `Stack` + `Positioned` vs `Wrap` vs `GridView.builder`?', 'widgets', 'Overlay badges = Stack; auto-wrapping chips = Wrap; uniform columns = GridView.', 'badge-க்கு Stack; chip வரிசைக்கு Wrap; card கட்டத்திற்கு GridView.builder.', 'Use `Stack` to layer badges/overlays, `Wrap` for variable-width chips that flow to the next line cleanly without overflow, and `GridView.builder` for lazy multi-column tiles.'),
      ('Navigation', 'Compare `Navigator.push`, `pushReplacement`, `pushAndRemoveUntil`, and `pop(result)` with real app examples.', 'navigation', 'Stack operations: Login uses `pushReplacement`/`pushAndRemoveUntil`.', 'Login முடிந்தவுடன் Back அழுத்தினால் மீண்டும் Login வராமல் இருக்க pushAndRemoveUntil.', 'Use `push` for detail screens, `pushReplacement` for splash→home, `pushAndRemoveUntil` on login/logout to clear history, and `pop(value)` to return a selected result to the caller.'),
      ('Forms & Input', 'How do `Form`, `GlobalKey<FormState>`, `TextEditingController`, and `FocusNode` work together?', 'forms', 'Validate all fields via `_formKey.currentState!.validate()`; dispose controllers!', 'Form validation-க்கு FormState; controller & FocusNode-ஐ dispose()-இல் மூடவும்.', 'Bind `TextFormField` validators inside a `Form` keyed by `GlobalKey<FormState>`. Call `validate()` before submitting, `save()` or read `controller.text`, and always dispose controllers and `FocusNode`s.'),
      ('Basic Storage', 'Compare `SharedPreferences`, local JSON files, and SQLite (`Floor`/`sqflite`).', 'storage', 'Small prefs vs binary blobs/files vs structured queryable data.', 'சிறிய setting-க்கு SharedPreferences; பெரிய structured data-க்கு SQLite/Floor.', 'Use `SharedPreferences` only for simple non-sensitive flags/settings (never passwords/JWT tokens!). Use files for documents/images and SQLite/Floor/Drift for relational queries and large lists.'),
      ('JSON & HTTP', 'Walk through fetching a REST API JSON list and converting it to typed Dart model classes safely.', 'JSON', 'Call client → check statusCode → `jsonDecode` → `Model.fromJson`.', 'statusCode சரிபார்த்து, jsonDecode செய்து, Model.fromJson மூலம் பாதுகாப்பாக மாற்றவும்.', 'Call `dio.get`/`http.get`, verify `200`, decode JSON into `List<dynamic>`, map each entry via `Model.fromJson`, and handle empty/null fields plus `SocketException`/timeouts cleanly.'),
      ('Hot Reload', 'Compare Hot Reload, Hot Restart, and Full Rebuild—when does each run?', 'hot reload', 'UI tweak = reload; state/initState reset = restart; plugin/asset = full rebuild.', 'UI மாற்றத்திற்கு reload; initState/global reset-க்கு restart; native plugin-க்கு rebuild.', 'Hot Reload injects updated code preserving state. Hot Restart restarts the Dart VM resetting in-memory state. Adding native Kotlin/Swift plugins, Gradle edits, or new native assets requires a full rebuild.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in basicsFund) {
      addQ(
        type: ResumeQuestionType.fundamentals,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Basic',
      );
    }

    // -------------------------------------------------------------------------
    // 2. BASIC ARCHITECTURE & STATE MANAGEMENT
    // -------------------------------------------------------------------------
    final basicsArch = <(String, String, String, String, String, String)>[
      ('setState Scope', 'What is "lifting state up", and why should you avoid wrapping an entire huge page in `setState`?', 'setState', 'Put state in the lowest common ancestor so only affected subtrees rebuild.', 'State-ஐ தேவையான சிறிய parent-இல் வைத்தால் முழு திரையும் rebuild ஆகாது.', 'Keep state local to the smallest widget that needs it; lift it to the lowest common parent only when siblings share it. Calling `setState` high up needlessly rebuilds unrelated static widgets.'),
      ('ValueNotifier', 'When is built-in `ValueNotifier` + `ValueListenableBuilder` simpler than adding Provider or BLoC?', 'state', 'Single counter, toggle, filter flag, or password-visibility icon.', 'ஒரே toggle அல்லது password show/hide-க்கு ValueNotifier மிகவும் எளிமையானது.', 'For a single primitive value (password toggle, checkbox, counter), `ValueNotifier` avoids external package boilerplate and rebuilds only the wrapped child widget.'),
      ('Widget Extract', 'Why is extracting reusable widgets as `class MyCard extends StatelessWidget` better than helper methods `Widget _buildCard()`?', 'widgets', 'Classes give Flutter independent build/Element boundaries and `const` support.', 'method-ஐ விட StatelessWidget class-க்கு const மற்றும் தனி Element boundary கிடைக்கும்.', 'A helper method runs inside the parent’s `build()` and cannot be `const` or reused with its own `BuildContext`/`Element`. Extracting a `StatelessWidget` class enables `const` caching and targeted rebuilds.'),
      ('Provider Intro', 'Explain `ChangeNotifier`, `notifyListeners()`, `context.watch()`, `context.read()`, and `context.select()` in Provider.', 'Provider', '`watch` rebuilds, `read` fires callbacks only, `select` listens to one field.', 'build-இல் watch/select; button onPressed-இல் எப்போதும் read() மட்டுமே.', 'Use `context.read()` inside `onPressed` (never `watch` in callbacks!), `context.watch()` to rebuild on changes, and `context.select((s) => s.count)` to rebuild only when one property changes.'),
      ('Folder Basics', 'How do you organize a beginner-to-mid Flutter project cleanly instead of putting everything inside `main.dart`?', 'folders', 'Group by `screens/`, `widgets/`, `models/`, `services/` (or feature folders).', 'screens, widgets, models, services எனத் தெளிவாகப் பிரித்தால் code பராமரிக்க எளிது.', 'Keep `main.dart` tiny (startup only), place theme/constants in `core/`, data models & API services in `data/`/`services/`, and split reusable UI widgets from full screens—graduating to feature folders as the app grows.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in basicsArch) {
      addQ(
        type: ResumeQuestionType.architecture,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Basic',
      );
    }

    // -------------------------------------------------------------------------
    // 3. BASIC DART & FLUTTER CODING (ALL WITH CODE!)
    // -------------------------------------------------------------------------
    final basicCoding = <(String, String, String, String, String, String, String)>[
      ('Dart OOP Code', 'Show the difference between `mixin`, `extends`, and `implements` in one compact runnable Dart example.', 'OOP', 'One superclass via `extends`, contract via `implements`, reuse via `with`.', 'extends = ஒரே parent; with = mixin; implements = contract override.', 'A class inherits concrete behavior from `extends` and mixins, while `implements` requires providing every method signature explicitly.', r'''abstract class Loggable { void log(String msg); }
mixin Timestamped { String stamp() => DateTime.now().toIso8601String(); }
class BaseService {}
class OrderService extends BaseService with Timestamped implements Loggable {
  @override
  void log(String msg) => print('[${stamp()}] $msg');
}'''),
      ('JSON Model', 'Write a safe Dart model class with `fromJson` and `toJson` handling nullable API fields cleanly.', 'JSON', 'Use default values (`?? ""`) and `(json[\'price\'] as num?)?.toDouble()`.', 'null வந்தாலும் crash ஆகாமல் ?? fallback உடன் fromJson எழுதுங்கள்.', 'Always cast numbers via `num?` first because JSON backends often send `10` (int) where `10.0` (double) is expected!', r'''class Product {
  const Product({required this.id, required this.name, required this.price});
  final String id;
  final String name;
  final double price;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] as String?)?.trim() ?? 'Unknown',
        price: (json['price'] as num?)?.toDouble() ?? 0.0,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'price': price};
}'''),
      ('Collections Code', 'Filter active users older than 21, sort alphabetically, and extract uppercase names in ONE clean Dart pipeline.', 'collections', 'Chain `.where`, `.toList()`, `..sort`, and `.map`.', 'where → sort → map மூலம் சுத்தமாக Dart list transform செய்யலாம்.', 'Chaining keeps transformations readable and avoids mutating the caller’s original list.', r'''List<String> adultNames(List<User> users) {
  final matches = users.where((u) => u.isActive && u.age >= 21).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return matches.map((u) => u.name.toUpperCase()).toList();
}'''),
      ('Null Safety Code', 'Refactor these verbose null checks using Dart’s `?.`, `??`, and pattern matching.', 'null safety', 'Use `user?.address?.city?.trim()` with `??` fallback.', '?. மற்றும் ?? சேர்த்தால் பல வரி if-else ஒரு வரியாகச் சுருங்கிவிடும்.', 'Concise null-aware chaining removes nested ifs and eliminates accidental `!` crashes.', r'''String getCity(User? user) {
  final city = user?.address?.city?.trim();
  return (city == null || city.isEmpty) ? 'Not provided' : city;
}'''),
      ('Form Validation', 'Write a `TextFormField` email + password form validator using `GlobalKey<FormState>`.', 'forms', 'Return `null` when valid, error string when invalid.', 'சரி என்றால் null; தவறு என்றால் error message String திருப்பி அனுப்பவும்.', 'Always trim email input, validate cleanly, and call `_formKey.currentState!.validate()` inside `onPressed`.', r'''final _formKey = GlobalKey<FormState>();

Form(
  key: _formKey,
  child: TextFormField(
    keyboardType: TextInputType.emailAddress,
    validator: (v) {
      final s = v?.trim() ?? '';
      if (s.isEmpty) return 'Email is required';
      return s.contains('@') ? null : 'Enter a valid email';
    },
  ),
);'''),
      ('ListView Builder', 'Write a clean `ListView.builder` with `ValueKey`, separator, empty state, and `RefreshIndicator`.', 'ListView', 'Guard empty state, use `ListView.separated`, assign stable `ValueKey(item.id)`.', 'empty state + ValueKey + ListView.separated எப்போதும் பாதுகாப்பான முறை.', 'Lazy building keeps scrolling smooth and `ValueKey` preserves row state during updates or deletes.', r'''RefreshIndicator(
  onRefresh: onReload,
  child: items.isEmpty
      ? const Center(child: Text('No records yet'))
      : ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) => ListTile(
            key: ValueKey(items[i].id),
            title: Text(items[i].title),
          ),
        ),
);'''),
      ('Stream Generator', 'Write a Dart `async*` countdown `Stream<int>` emitting 5 → 0 once per second.', 'Stream', 'Use `async*`, `yield`, and `await Future.delayed`.', 'async* + yield பயன்படுத்தி எளிய Stream உருவாக்கலாம்.', 'Remember to cancel any `StreamSubscription` in `dispose()` or consume it inside a `StreamBuilder`.', r'''Stream<int> countdown(int start) async* {
  for (var i = start; i >= 0; i--) {
    yield i;
    await Future.delayed(const Duration(seconds: 1));
  }
}'''),
      ('Dart Palindrome', 'Write a Dart function checking whether a string is a palindrome ignoring case and spaces/punctuation.', 'DSA', 'Keep alphanumeric lowercase chars and compare two pointers from both ends.', 'two-pointer முறை O(n) நேரம் மற்றும் கூடுதல் reverse string தவிர்க்கும்.', 'Normalizing non-alphanumeric chars handles phrases like `"A man, a plan, a canal: Panama"` cleanly.', r'''bool isPalindrome(String input) {
  final s = input.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  for (var l = 0, r = s.length - 1; l < r; l++, r--) {
    if (s[l] != s[r]) return false;
  }
  return true;
}'''),
      ('FutureBuilder Fix', 'Fix the classic beginner bug where `FutureBuilder` re-calls the API every time `setState` runs.', 'FutureBuilder', 'Initialize `late final Future<List<Item>> _future;` inside `initState()`.', 'build()-க்கு வெளியே initState()-இல் Future-ஐ cache செய்யுங்கள்.', 'Creating the future inside `build()` resets loading and spams the backend on unrelated rebuilds.', r'''class _PageState extends State<Page> {
  late Future<List<String>> _future;

  @override
  void initState() {
    super.initState();
    _future = api.fetchItems(); // Cached once!
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
        future: _future,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const CircularProgressIndicator();
          }
          if (snap.hasError) return Text('Error: ${snap.error}');
          return Text('Loaded: ${snap.data?.length ?? 0}');
        },
      );
}'''),
      ('Navigator Result', 'Pass an item to a second screen and read back the updated string returned via `Navigator.pop`.', 'navigation', '`final result = await Navigator.push<String>(...);` + check `if (!mounted) return;`.', 'await Navigator.push<String> செய்து, பிறகு mounted சரிபார்த்து UI புதுப்பிக்கவும்.', 'Typing `push<String>` makes the returned value type-safe; guard with `if (!mounted) return;` before using `setState` or `context`.', r'''Future<void> openEditor() async {
  final updated = await Navigator.of(context).push<String>(
    MaterialPageRoute(builder: (_) => const EditScreen()),
  );
  if (!mounted || updated == null) return;
  setState(() => _title = updated);
}'''),
    ];
    for (final (cat, q, focus, tip, ta, ans, code) in basicCoding) {
      addQ(
        type: ResumeQuestionType.coding,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        code: code,
        difficulty: 'Basic',
      );
    }

    // -------------------------------------------------------------------------
    // 4. BASIC REAL-TIME DEBUGGING SCENARIOS
    // -------------------------------------------------------------------------
    final basicScenarios = <(String, String, String, String, String, String)>[
      ('RenderFlex Error', 'You see the yellow-and-black `"RenderFlex overflowed by 42 pixels"` banner in a `Row` or `Column`. How do you fix it?', 'overflow', 'Wrap text/child in `Expanded`/`Flexible`, or `SingleChildScrollView` / `Wrap`.', 'Row-இல் Expanded/Flexible; Column-இல் keyboard வரும்போது SingleChildScrollView.', 'Inside a `Row`, wrap long `Text` in `Expanded` (with `overflow: TextOverflow.ellipsis`). Inside a `Column` (especially with a keyboard), use `SingleChildScrollView` or `Expanded` on the scrollable body.'),
      ('Unbounded Height', 'Why does placing a `ListView` inside a `Column` throw `"Vertical viewport was given unbounded height"`?', 'layout', '`Column` gives infinite vertical constraint; wrap `ListView` in `Expanded`.', 'Column உயரம் வரம்பில்லாதது; ListView-ஐ Expanded-க்குள் வையுங்கள்.', '`Column` asks children how tall they want to be, while `ListView` tries to expand infinitely. Wrapping `ListView` in `Expanded` supplies a finite bounded height.'),
      ('No Scaffold Found', 'You tap a button inside `build()` and get `"No ScaffoldMessenger widget found"` or `"Navigator operation requested with context..."`. Why?', 'context', 'Your `BuildContext` is above `MaterialApp`/`Scaffold`—use a child widget or `Builder`.', 'context எப்போதும் MaterialApp/Scaffold-க்கு கீழே இருக்க வேண்டும்.', '`Theme.of`, `Navigator.of`, and `ScaffoldMessenger.of` walk *up* the widget tree. Put the screen inside `home:` of `MaterialApp` as its own widget class (or use `Builder`).'),
      ('Image Slow/Fail', 'A network image shows blank or crashes when offline/404. How do you handle loading and broken URLs cleanly?', 'images', 'Add `loadingBuilder` / `errorBuilder` (or `CachedNetworkImage`) + resize hints.', 'errorBuilder + placeholder + cacheWidth சேர்த்தால் UX பாதுகாப்பாக இருக்கும்.', 'Provide a placeholder/shimmer while loading, an `errorBuilder` fallback icon for 404/offline, and `cacheWidth`/`cacheHeight` so huge photos don’t waste RAM.'),
      ('Keyboard Overlap', 'When a user taps the bottom `TextField` in "${pj(0)}", the soft keyboard covers the Submit button. How do you fix it?', 'keyboard', 'Use `resizeToAvoidBottomInset: true` + `SingleChildScrollView` / `viewInsets.bottom`.', 'SingleChildScrollView மற்றும் MediaQuery.viewInsets.bottom பயன்படுத்தவும்.', 'Ensure `Scaffold.resizeToAvoidBottomInset` is true, wrap the form in `SingleChildScrollView`, and in bottom sheets pad by `MediaQuery.of(context).viewInsets.bottom`.'),
    ];
    for (final (cat, q, focus, tip, ta, ans) in basicScenarios) {
      addQ(
        type: ResumeQuestionType.realTimeScenario,
        category: cat,
        question: q,
        focus: focus,
        tip: tip,
        tamilTip: ta,
        answer: ans,
        difficulty: 'Basic',
      );
    }
  }
}
