import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

const navy = Color(0xFF102D50);
const gold = Color(0xFFC6A45A);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Configure these values using --dart-define. Never put the service-role
  // key in a mobile app. The anon/publishable key is intended for client use.
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  runApp(const EmmanuelApafaApp());
}

bool get backendConfigured {
  try {
    Supabase.instance.client;
    return true;
  } catch (_) {
    return false;
  }
}

class EmmanuelApafaApp extends StatelessWidget {
  const EmmanuelApafaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emmanuel School - APAFA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final dniController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  bool obscure = true;
  String? error;

  @override
  void dispose() {
    dniController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    final dni = dniController.text.trim();
    final password = passwordController.text;

    if (!RegExp(r'^\d{8}$').hasMatch(dni)) {
      setState(() => error = 'Ingresa un DNI válido de 8 dígitos.');
      return;
    }
    if (password.isEmpty) {
      setState(() => error = 'Ingresa tu contraseña.');
      return;
    }
    if (!backendConfigured) {
      setState(() => error =
          'Falta configurar Supabase. Revisa el archivo README.md.');
      return;
    }

    setState(() { loading = true; error = null; });
    try {
      // DNI login is resolved by a server-side Edge Function.
      // The function maps the verified DNI to the private Auth identity.
      final response = await Supabase.instance.client.functions.invoke(
        'login-dni',
        body: {'dni': dni, 'password': password},
      );
      final data = response.data;
      if (response.status != 200 || data is! Map || data['access_token'] == null) {
        throw const AuthException('No se pudo iniciar sesión.');
      }

      await Supabase.instance.client.auth.setSession(
        data['refresh_token'] as String,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeRouter()),
      );
    } catch (_) {
      if (mounted) {
        setState(() => error = 'No se pudo iniciar sesión. Verifica tus datos o consulta al administrador.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CircleAvatar(
                        radius: 34,
                        backgroundColor: navy,
                        child: Icon(Icons.school, color: gold, size: 36),
                      ),
                      const SizedBox(height: 18),
                      const Text('EMMANUEL SCHOOL',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: navy)),
                      const Text('SISTEMA VIRTUAL APAFA',
                          textAlign: TextAlign.center,
                          style: TextStyle(letterSpacing: 1.1, color: Colors.black54)),
                      const SizedBox(height: 28),
                      const Text('Ingreso al sistema',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      TextField(
                        controller: dniController,
                        keyboardType: TextInputType.number,
                        maxLength: 8,
                        decoration: const InputDecoration(
                          labelText: 'DNI',
                          hintText: 'Ingresa los 8 dígitos',
                          prefixIcon: Icon(Icons.badge_outlined),
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: passwordController,
                        obscureText: obscure,
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => obscure = !obscure),
                            icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                          ),
                        ),
                        onSubmitted: (_) => login(),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(error!, style: const TextStyle(color: Colors.red)),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: navy, padding: const EdgeInsets.all(15)),
                        onPressed: loading ? null : login,
                        child: loading
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('INGRESAR'),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Acceso exclusivo para usuarios autorizados de APAFA.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeRouter extends StatelessWidget {
  const HomeRouter({super.key});

  Future<String?> _role() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;
    final row = await Supabase.instance.client
        .from('usuarios')
        .select('rol,activo')
        .eq('id', user.id)
        .maybeSingle();
    if (row == null || row['activo'] != true) return null;
    return row['rol'] as String?;
  }

  @override
  Widget build(BuildContext context) {
    if (!backendConfigured || Supabase.instance.client.auth.currentUser == null) {
      return const LoginPage();
    }
    return FutureBuilder<String?>(
      future: _role(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError || snapshot.data == null) {
          return const Scaffold(
            body: Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Tu cuenta no tiene un rol activo. Comunícate con la presidencia de APAFA.'),
            )),
          );
        }
        if (snapshot.data == 'padre') return const ParentPortalPage();
        if (['presidente', 'secretario', 'vocal'].contains(snapshot.data)) {
          return const DashboardPage();
        }
        return const Scaffold(body: Center(child: Text('Rol no autorizado.')));
      },
    );
  }
}

class ParentPortalPage extends StatefulWidget {
  const ParentPortalPage({super.key});
  @override
  State<ParentPortalPage> createState() => _ParentPortalPageState();
}

class _ParentPortalPageState extends State<ParentPortalPage> {
  bool loading = true;
  String? familyCode;
  List<Map<String, dynamic>> records = [];
  String? error;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final db = Supabase.instance.client;
      final parent = await db.from('padres')
          .select('familia_id,familias(codigo)')
          .eq('auth_user_id', db.auth.currentUser!.id)
          .single();
      familyCode = parent['familias']?['codigo']?.toString();
      final familyId = parent['familia_id'].toString();
      final data = await db.from('asistencias_familia')
          .select('estado,metodo,fecha_registro,actividades(nombre,tipo,fecha)')
          .eq('familia_id', familyId)
          .order('fecha_registro', ascending: false);
      records = List<Map<String, dynamic>>.from(data);
    } catch (_) {
      error = 'No se pudo cargar el historial. Verifica que tu cuenta esté vinculada a una familia.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi familia · APAFA'),
        actions: [IconButton(onPressed: signOut, icon: const Icon(Icons.logout), tooltip: 'Cerrar sesión')],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(16)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('EMMANUEL SCHOOL', style: TextStyle(color: gold, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  Text('Familia ${familyCode ?? ''}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  const Text('Historial de participación familiar', style: TextStyle(color: Colors.white70)),
                ]),
              ),
              const SizedBox(height: 16),
              const Text('Mis asistencias', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              if (error != null) Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(error!, style: const TextStyle(color: Colors.red)),
              ),
              if (records.isEmpty && error == null)
                const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Todavía no hay asistencias registradas.'))),
              ...records.map((r) {
                final activity = r['actividades'] as Map<String, dynamic>?;
                final status = r['estado']?.toString() ?? 'pendiente';
                final color = status == 'presente' ? Colors.green : (status == 'justificado' ? Colors.orange : Colors.blueGrey);
                return Card(child: ListTile(
                  leading: Icon(Icons.event_available, color: navy),
                  title: Text(activity?['nombre']?.toString() ?? 'Actividad APAFA'),
                  subtitle: Text('${activity?['fecha'] ?? ''} · ${activity?['tipo'] ?? ''}'),
                  trailing: Text(status.toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
                ));
              }),
            ]),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int index = 0;
  final titles = const ['Resumen', 'Familias', 'Actividades', 'Asistencia'];

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      OverviewTab(),
      FamiliesTab(),
      ActivitiesTab(),
      AttendanceTab(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('EMMANUEL SCHOOL', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Text('APAFA · ${titles[index]}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
        actions: [
          IconButton(tooltip: 'Cerrar sesión', onPressed: signOut, icon: const Icon(Icons.logout)),
        ],
      ),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Familias'),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), label: 'Actividades'),
          NavigationDestination(icon: Icon(Icons.fact_check_outlined), label: 'Asistencia'),
        ],
      ),
    );
  }
}

class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(18)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('PANEL DE ADMINISTRACIÓN', style: TextStyle(color: gold, letterSpacing: 1)),
            SizedBox(height: 8),
            Text('Bienvenido, Presidente', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text('Gestión de familias y participación institucional', style: TextStyle(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 18),
        const Text('Resumen general', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        const Wrap(spacing: 10, runSpacing: 10, children: [
          MetricCard(label: 'Familias', value: '—', icon: Icons.groups),
          MetricCard(label: 'Actividades', value: '—', icon: Icons.event),
          MetricCard(label: 'Asistencias', value: '—', icon: Icons.check_circle_outline),
          MetricCard(label: 'Pendientes', value: '—', icon: Icons.pending_actions),
        ]),
        const SizedBox(height: 18),
        const Text('Los indicadores se cargarán desde la base de datos una vez configurado Supabase.',
            style: TextStyle(color: Colors.black54)),
      ],
    );
  }
}

class MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const MetricCard({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 155,
    child: Card(child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: gold),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.black54)),
      ]),
    )),
  );
}

class FamiliesTab extends StatefulWidget {
  const FamiliesTab({super.key});
  @override
  State<FamiliesTab> createState() => _FamiliesTabState();
}

class _FamiliesTabState extends State<FamiliesTab> {
  final search = TextEditingController();
  List<Map<String, dynamic>> rows = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      final data = await Supabase.instance.client.from('familias')
          .select('id,codigo,estado,created_at,padres(id,nombres,apellidos,telefono,activo),estudiantes(id,nombres,apellidos,grado,seccion,activo)')
          .order('codigo');
      if (mounted) setState(() { rows = List<Map<String, dynamic>>.from(data); loading = false; error = null; });
    } catch (_) {
      if (mounted) setState(() { error = 'No se pudieron cargar las familias. Verifica permisos, esquema y conexión.'; loading = false; });
    }
  }

  Future<void> addFamily() async {
    final code = TextEditingController(), names = TextEditingController(), surnames = TextEditingController();
    final dni = TextEditingController(), phone = TextEditingController(), password = TextEditingController();
    final key = GlobalKey<FormState>();
    final created = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Registrar familia y primer padre/madre'),
      content: SizedBox(width: 460, child: Form(key: key, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: code, decoration: const InputDecoration(labelText: 'Código familiar (ej. F-001)'), validator: (v) => v == null || v.trim().isEmpty ? 'Campo obligatorio' : null),
        TextFormField(controller: names, decoration: const InputDecoration(labelText: 'Nombres'), validator: (v) => v == null || v.trim().isEmpty ? 'Campo obligatorio' : null),
        TextFormField(controller: surnames, decoration: const InputDecoration(labelText: 'Apellidos'), validator: (v) => v == null || v.trim().isEmpty ? 'Campo obligatorio' : null),
        TextFormField(controller: dni, keyboardType: TextInputType.number, maxLength: 8, decoration: const InputDecoration(labelText: 'DNI (8 dígitos)'), validator: (v) => v == null || !RegExp(r'^\d{8}$').hasMatch(v.trim()) ? 'DNI inválido' : null),
        TextFormField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Celular (opcional)')),
        TextFormField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña inicial (mínimo 10 caracteres)'), validator: (v) => v == null || v.length < 10 ? 'Usa al menos 10 caracteres' : null),
      ])))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(ctx, true); }, child: const Text('Crear familia'))],
    ));
    if (created == true) {
      try {
        final result = await Supabase.instance.client.functions.invoke('provision-family', body: {'codigo': code.text.trim(), 'nombres': names.text.trim(), 'apellidos': surnames.text.trim(), 'dni': dni.text.trim(), 'telefono': phone.text.trim(), 'password': password.text});
        if (result.status != 200) throw Exception('Provision failed');
        await load();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Familia y primera cuenta creadas.')));
      } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo crear. Comprueba que provision-family esté desplegada y que el DNI sea único.'))); }
    }
    code.dispose(); names.dispose(); surnames.dispose(); dni.dispose(); phone.dispose(); password.dispose();
  }

  Future<void> familyDetail(Map<String, dynamic> family) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => FamilyDetailPage(family: family)));
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.toLowerCase();
    final filtered = rows.where((r) => (r['codigo'] ?? '').toString().toLowerCase().contains(q)).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [const Expanded(child: Text('Padrón de familias', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))), FilledButton.icon(onPressed: addFamily, icon: const Icon(Icons.add), label: const Text('Nueva'))]),
      const SizedBox(height: 12),
      TextField(controller: search, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar código familiar', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      if (loading) const Center(child: CircularProgressIndicator()),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      if (!loading && error == null && filtered.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No hay familias registradas.'))),
      ...filtered.map((r) {
        final parents = (r['padres'] as List? ?? []).length;
        final students = (r['estudiantes'] as List? ?? []).length;
        return Card(child: ListTile(onTap: () => familyDetail(r), leading: const CircleAvatar(backgroundColor: navy, child: Icon(Icons.home, color: Colors.white)), title: Text('Familia ${r['codigo']}'), subtitle: Text('$parents padre(s)/madre(s) · $students estudiante(s) · ${r['estado']}'), trailing: const Icon(Icons.chevron_right)));
      }),
    ]);
  }
}

class FamilyDetailPage extends StatefulWidget {
  final Map<String, dynamic> family;
  const FamilyDetailPage({super.key, required this.family});
  @override
  State<FamilyDetailPage> createState() => _FamilyDetailPageState();
}

class _FamilyDetailPageState extends State<FamilyDetailPage> {
  late Map<String, dynamic> family;
  bool busy = false;
  @override
  void initState() { super.initState(); family = widget.family; }

  Future<void> refresh() async {
    final row = await Supabase.instance.client.from('familias').select('id,codigo,estado,padres(id,nombres,apellidos,telefono,activo),estudiantes(id,nombres,apellidos,grado,seccion,activo)').eq('id', family['id']).single();
    if (mounted) setState(() => family = Map<String, dynamic>.from(row));
  }

  Future<void> addParent() async {
    final names = TextEditingController(), surnames = TextEditingController(), dni = TextEditingController(), phone = TextEditingController(), password = TextEditingController();
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Vincular segundo padre/madre'), content: SizedBox(width: 430, child: Form(key: key, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(controller: names, decoration: const InputDecoration(labelText: 'Nombres'), validator: (v) => v == null || v.trim().isEmpty ? 'Obligatorio' : null),
      TextFormField(controller: surnames, decoration: const InputDecoration(labelText: 'Apellidos'), validator: (v) => v == null || v.trim().isEmpty ? 'Obligatorio' : null),
      TextFormField(controller: dni, keyboardType: TextInputType.number, maxLength: 8, decoration: const InputDecoration(labelText: 'DNI'), validator: (v) => v == null || !RegExp(r'^\d{8}$').hasMatch(v.trim()) ? 'DNI inválido' : null),
      TextFormField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Celular')),
      TextFormField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña inicial'), validator: (v) => v == null || v.length < 10 ? 'Mínimo 10 caracteres' : null),
    ])))), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(ctx, true); }, child: const Text('Vincular'))]));
    if (ok == true) {
      setState(() => busy = true);
      try {
        final result = await Supabase.instance.client.functions.invoke('provision-parent', body: {'familia_id': family['id'], 'nombres': names.text.trim(), 'apellidos': surnames.text.trim(), 'dni': dni.text.trim(), 'telefono': phone.text.trim(), 'password': password.text});
        if (result.status != 200) throw Exception('Failed');
        await refresh();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Segundo padre/madre vinculado con acceso independiente.')));
      } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo vincular. Revisa el DNI y el despliegue de provision-parent.'))); }
      finally { if (mounted) setState(() => busy = false); }
    }
    names.dispose(); surnames.dispose(); dni.dispose(); phone.dispose(); password.dispose();
  }

  Future<void> addStudent() async {
    final names = TextEditingController(), surnames = TextEditingController(), grade = TextEditingController(), section = TextEditingController();
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Agregar estudiante'), content: SizedBox(width: 430, child: Form(key: key, child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextFormField(controller: names, decoration: const InputDecoration(labelText: 'Nombres'), validator: (v) => v == null || v.trim().isEmpty ? 'Obligatorio' : null),
      TextFormField(controller: surnames, decoration: const InputDecoration(labelText: 'Apellidos'), validator: (v) => v == null || v.trim().isEmpty ? 'Obligatorio' : null),
      TextFormField(controller: grade, decoration: const InputDecoration(labelText: 'Grado (ej. 5.° primaria)'), validator: (v) => v == null || v.trim().isEmpty ? 'Obligatorio' : null),
      TextFormField(controller: section, decoration: const InputDecoration(labelText: 'Sección (ej. A)'), validator: (v) => v == null || v.trim().isEmpty ? 'Obligatorio' : null),
    ]))), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), FilledButton(onPressed: () { if (key.currentState!.validate()) Navigator.pop(ctx, true); }, child: const Text('Guardar'))]));
    if (ok == true) {
      try {
        await Supabase.instance.client.from('estudiantes').insert({'familia_id': family['id'], 'nombres': names.text.trim(), 'apellidos': surnames.text.trim(), 'grado': grade.text.trim(), 'seccion': section.text.trim()});
        await refresh();
      } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo registrar al estudiante.'))); }
    }
    names.dispose(); surnames.dispose(); grade.dispose(); section.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parents = List<Map<String, dynamic>>.from(family['padres'] ?? []);
    final students = List<Map<String, dynamic>>.from(family['estudiantes'] ?? []);
    return Scaffold(appBar: AppBar(title: Text('Familia ${family['codigo']}')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(14)), child: const Text('FICHA FAMILIAR EMMANUEL SCHOOL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: .5))),
      const SizedBox(height: 18),
      Row(children: [const Expanded(child: Text('Padres y apoderados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))), OutlinedButton.icon(onPressed: busy ? null : addParent, icon: const Icon(Icons.person_add_alt_1), label: const Text('Agregar'))]),
      ...parents.map((p) => Card(child: ListTile(leading: const Icon(Icons.person, color: navy), title: Text('${p['nombres']} ${p['apellidos']}'), subtitle: Text(p['telefono']?.toString() ?? 'Sin celular registrado'), trailing: const Icon(Icons.verified_user_outlined)))),
      const SizedBox(height: 14),
      Row(children: [const Expanded(child: Text('Estudiantes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))), OutlinedButton.icon(onPressed: addStudent, icon: const Icon(Icons.add), label: const Text('Agregar'))]),
      if (students.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('Aún no hay estudiantes vinculados.'))),
      ...students.map((s) => Card(child: ListTile(leading: const Icon(Icons.school_outlined, color: navy), title: Text('${s['nombres']} ${s['apellidos']}'), subtitle: Text('Grado: ${s['grado']} · Sección: ${s['seccion']}')))),
      if (busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
    ]));
  }
}

class ActivitiesTab extends StatefulWidget {
  const ActivitiesTab({super.key});
  @override
  State<ActivitiesTab> createState() => _ActivitiesTabState();
}

class _ActivitiesTabState extends State<ActivitiesTab> {
  List<Map<String, dynamic>> rows = [];
  bool loading = true;
  String? error;
  final name = TextEditingController();
  String type = 'faena';
  DateTime date = DateTime.now();

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { name.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      final data = await Supabase.instance.client.from('actividades')
          .select('id,nombre,tipo,fecha,estado')
          .order('fecha', ascending: false);
      if (mounted) setState(() { rows = List<Map<String, dynamic>>.from(data); loading = false; });
    } catch (_) {
      if (mounted) setState(() { error = 'No se pudieron cargar las actividades.'; loading = false; });
    }
  }

  Future<void> create() async {
    if (name.text.trim().isEmpty) return;
    try {
      await Supabase.instance.client.from('actividades').insert({
        'nombre': name.text.trim(),
        'tipo': type,
        'fecha': DateFormat('yyyy-MM-dd').format(date),
        'estado': 'programada',
      });
      name.clear();
      await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Actividad registrada.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo guardar. Verifica tus permisos.')));
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('Actividades APAFA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Nueva actividad', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre de la actividad', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        value: type,
        decoration: const InputDecoration(labelText: 'Tipo', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: 'faena', child: Text('Faena')),
          DropdownMenuItem(value: 'reunion', child: Text('Reunión')),
          DropdownMenuItem(value: 'asamblea', child: Text('Asamblea')),
          DropdownMenuItem(value: 'institucional', child: Text('Actividad institucional')),
        ],
        onChanged: (v) => setState(() => type = v ?? 'faena'),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () async {
          final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100));
          if (picked != null) setState(() => date = picked);
        },
        icon: const Icon(Icons.calendar_month),
        label: Text(DateFormat('dd/MM/yyyy').format(date)),
      ),
      const SizedBox(height: 10),
      FilledButton(onPressed: create, child: const Text('Guardar actividad')),
    ]))),
    if (loading) const Center(child: CircularProgressIndicator()),
    if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
    ...rows.map((r) => Card(child: ListTile(
      leading: const Icon(Icons.event_note, color: navy),
      title: Text(r['nombre']?.toString() ?? ''),
      subtitle: Text('${r['tipo']} · ${r['fecha']}'),
      trailing: Text(r['estado']?.toString() ?? ''),
    ))),
  ]);
}

class AttendanceTab extends StatefulWidget {
  const AttendanceTab({super.key});
  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<AttendanceTab> {
  List<Map<String, dynamic>> activities = [];
  List<Map<String, dynamic>> families = [];
  String? activityId;
  bool loading = true;
  String? error;
  final statuses = <String, String>{};

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final a = await Supabase.instance.client.from('actividades')
          .select('id,nombre,fecha').order('fecha', ascending: false);
      final f = await Supabase.instance.client.from('familias')
          .select('id,codigo').eq('estado', 'activo').order('codigo');
      if (mounted) setState(() {
        activities = List<Map<String, dynamic>>.from(a);
        families = List<Map<String, dynamic>>.from(f);
        activityId = activities.isNotEmpty ? activities.first['id'].toString() : null;
        loading = false;
      });
      if (activityId != null) await loadExistingAttendance();
    } catch (_) {
      if (mounted) setState(() { error = 'No se pudieron cargar los datos de asistencia.'; loading = false; });
    }
  }

  Future<void> loadExistingAttendance() async {
    if (activityId == null) return;
    try {
      final data = await Supabase.instance.client.from('asistencias_familia')
          .select('familia_id,estado').eq('actividad_id', activityId!);
      if (!mounted) return;
      setState(() {
        statuses.clear();
        for (final row in data) { statuses[row['familia_id'].toString()] = row['estado'].toString(); }
      });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo recuperar el registro previo de asistencia.')));
    }
  }

  Future<void> save() async {
    if (activityId == null) return;
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      for (final family in families) {
        final id = family['id'].toString();
        final status = statuses[id];
        if (status == null) continue;
        await Supabase.instance.client.from('asistencias_familia').upsert({
          'familia_id': id,
          'actividad_id': activityId,
          'estado': status,
          'metodo': 'manual',
          'registrado_por': userId,
        }, onConflict: 'familia_id,actividad_id');
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Asistencias guardadas.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudieron guardar las asistencias. Revisa los permisos RLS.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Asistencia por familia', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      DropdownButtonFormField<String>(
        value: activityId,
        decoration: const InputDecoration(labelText: 'Actividad', border: OutlineInputBorder()),
        items: activities.map((a) => DropdownMenuItem(
          value: a['id'].toString(), child: Text('${a['nombre']} · ${a['fecha']}'),
        )).toList(),
        onChanged: (v) async { setState(() { activityId = v; statuses.clear(); }); await loadExistingAttendance(); },
      ),
      const SizedBox(height: 12),
      ...families.map((f) {
        final id = f['id'].toString();
        return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Familia ${f['codigo']}', style: const TextStyle(fontWeight: FontWeight.bold)),
          DropdownButton<String>(
            isExpanded: true,
            value: statuses[id] ?? 'pendiente',
            items: const [
              DropdownMenuItem(value: 'presente', child: Text('Presente')),
              DropdownMenuItem(value: 'ausente', child: Text('Ausente')),
              DropdownMenuItem(value: 'justificado', child: Text('Justificado')),
              DropdownMenuItem(value: 'pendiente', child: Text('Pendiente')),
            ],
            onChanged: (v) => setState(() => statuses[id] = v ?? 'pendiente'),
          ),
        ])));
      }),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: save, icon: const Icon(Icons.save), label: const Text('Guardar asistencias')),
    ]);
  }
}
