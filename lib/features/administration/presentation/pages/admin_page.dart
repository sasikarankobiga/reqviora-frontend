import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../projects/application/projects_providers.dart';
import '../../data/repositories/admin_repository.dart';
import '../../../studio_v7/presentation/studio_ui.dart';
import '../../../../l10n/app_localizations.dart';

class AdminPage extends ConsumerStatefulWidget {
  const AdminPage({super.key});
  @override
  ConsumerState<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends ConsumerState<AdminPage> {
  final _code = TextEditingController();
  final _search = TextEditingController();
  final _status = TextEditingController();
  AdminSection _section = AdminSection.overview;
  bool _authorized = false;
  bool _busy = false;
  String? _error;
  dynamic _result;
  int _page = 1;
  int _generation = 0;
  late int _sessionGeneration;

  @override
  void initState() {
    super.initState();
    _sessionGeneration = authSession.generation;
    authSession.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (_sessionGeneration == authSession.generation) return;
    _sessionGeneration = authSession.generation;
    _generation++;
    if (!mounted) return;
    setState(() {
      _authorized = false;
      _busy = false;
      _result = null;
      _error = null;
      _section = AdminSection.overview;
      _page = 1;
      _code.clear();
      _search.clear();
      _status.clear();
    });
  }

  @override
  void dispose() {
    authSession.removeListener(_sessionChanged);
    _code.dispose();
    _search.dispose();
    _status.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    if (_busy || isLocalDemo || !authSession.authenticated) return;
    final code = _code.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      setState(() => _error = 'Enter a fresh six-digit authenticator code.');
      return;
    }
    final status = int.tryParse(_status.text.trim());
    if (_section == AdminSection.audit &&
        _status.text.trim().isNotEmpty &&
        (status == null || status < 100 || status > 599)) {
      setState(() => _error = 'Enter an HTTP status between 100 and 599.');
      return;
    }
    final generation = ++_generation;
    final section = _section;
    final search = _search.text;
    _code.clear();
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final data = await AdminRepository(
        ref.read(apiClientProvider),
      ).read(section, code, page: page, search: search, statusCode: status);
      if (!mounted || generation != _generation) return;
      final valid =
          section.paged
              ? data is Map && data['items'] is List && data['total'] is num
              : section == AdminSection.roles
              ? data is List
              : data is Map;
      if (!valid) throw const FormatException('Unexpected admin response.');
      setState(() {
        _authorized = true;
        _result = data;
        _page = page;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      final status = error is ApiException ? error.statusCode : null;
      setState(() {
        if (status == 401 || status == 403) {
          _authorized = false;
          _section = AdminSection.overview;
          _page = 1;
          _search.clear();
          _status.clear();
        }
        _error = switch (status) {
          401 =>
            'Authentication or MFA verification failed. Use a fresh code or sign in again.',
          403 => 'Your account is not authorized for administration.',
          429 => 'Too many requests. Try again later.',
          404 => 'This API is unavailable on the connected backend.',
          _ => 'Unable to load administration data. Please try again.',
        };
      });
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  void _select(AdminSection section) {
    if (_busy || !_authorized) return;
    setState(() {
      _section = section;
      _result = null;
      _error = null;
      _page = 1;
      _code.clear();
      _search.clear();
      _status.clear();
    });
  }

  String _label(String field) => field.replaceAllMapped(
    RegExp(r'[A-Z]'),
    (match) => ' ${match[0]!.toLowerCase()}',
  );
  String _value(dynamic value) =>
      value is String || value is num || value is bool
          ? '$value'
          : 'Not supplied';

  Widget _record(Map<dynamic, dynamic> record, List<String> fields) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final field in fields)
            if (record.containsKey(field))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: SelectableText(
                  '${_label(field)}: ${_value(record[field])}',
                ),
              ),
        ],
      ),
    ),
  );

  Widget _data() {
    final data = _result;
    if (data == null) {
      return const Text('Enter a fresh MFA code and load data.');
    }
    final items =
        data is List
            ? data
            : data is Map
            ? data['items']
            : null;
    if (items is List) {
      final total =
          data is Map && data['total'] is num ? data['total'] as num : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (total != null) Text('Total records: $total'),
          if (items.isEmpty) const Text('No matching records.'),
          for (final item in items)
            if (item is Map) _record(item, _section.fields),
          if (_section.paged)
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: _page == 1 ? null : () => _load(_page - 1),
                  child: const Text('Previous'),
                ),
                Text('Page $_page'),
                OutlinedButton(
                  onPressed:
                      total == null || _page * 20 >= total
                          ? null
                          : () => _load(_page + 1),
                  child: const Text('Next'),
                ),
              ],
            ),
        ],
      );
    }
    if (data is Map) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _record(data, _section.fields),
          if (_section == AdminSection.health && data['checks'] is List)
            for (final check in data['checks'] as List)
              if (check is Map) _record(check, ['name', 'status']),
        ],
      );
    }
    return const Text('Unexpected response.');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final canRead = !isLocalDemo && authSession.authenticated;
    final links = <(String, IconData, String)>[
      ('MCP grants', Icons.key_outlined, '/admin/mcp-grants'),
      ('Export diagnostics', Icons.inventory_2_outlined, '/admin/export-diagnostics'),
      ('Validation health', Icons.fact_check_outlined, '/administration/validation-health'),
      ('AI job queue', Icons.hourglass_top_outlined, '/administration/ai-queue'),
      ('Platform & incidents', Icons.settings_suggest_outlined, '/administration/settings-incidents'),
      ('Admin account', Icons.manage_accounts_outlined, '/administration/profile-sessions'),
      ('Billing oversight', Icons.receipt_long_outlined, '/administration/billing'),
      ('Privacy approvals', Icons.privacy_tip_outlined, '/administration/privacy'),
      ('AI usage accounting', Icons.data_usage_outlined, '/administration/ai-usage'),
      ('Billing reconciliation', Icons.rule_outlined, '/administration/reconciliation'),
      ('Private storage review', Icons.inventory_2_outlined, '/administration/storage-review'),
    ];
    Widget panel() => ListView(padding: const EdgeInsets.all(23), children: [
      Row(children:[studioTag('ADMINISTRATION',icon:Icons.admin_panel_settings_outlined),const Spacer(),studioTag('Backend authorized · MFA per read',tint:const Color(0xFF9E6A23))]),
      const SizedBox(height:13),
      heading(_authorized?_section.label:'Secure admin access',subtitle:'Operational metadata only. No project ideas, documents, blueprints or user secrets are displayed.'),
      const SizedBox(height:18),
      if(!canRead) studioCard(child:Row(children:[Icon(Icons.lock_outline,color:muted),SizedBox(width:10),Expanded(child:Text(l10n.adminRequiresAuthentication))]))
      else ...[
        if(_section.searchable)Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:_search,maxLength:120,enabled:!_busy,decoration:const InputDecoration(labelText:'Search allowlisted metadata',prefixIcon:Icon(Icons.search)))),
        if(_section==AdminSection.audit)Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:_status,enabled:!_busy,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'HTTP status filter (optional)'))),
        studioCard(color:const Color(0xFFFAF9FF),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('Verify each admin data request',style:TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:ink)),
          const SizedBox(height:5),const Text('A fresh six-digit authenticator code is required by the backend for every protected read.',style:TextStyle(fontSize:12,color:muted)),
          const SizedBox(height:13),
          TextField(controller:_code,enabled:!_busy,obscureText:true,autocorrect:false,enableSuggestions:false,keyboardType:TextInputType.number,maxLength:6,decoration:const InputDecoration(labelText:'Authenticator code',prefixIcon:Icon(Icons.shield_outlined)),onSubmitted:(_)=>_load(1)),
          const SizedBox(height:9),FilledButton.icon(onPressed:_busy?null:()=>_load(1),icon:const Icon(Icons.verified_user_outlined),label:Text(_authorized?'Refresh protected data':'Verify admin access')),
        ])),
        if(_busy)const Padding(padding:EdgeInsets.all(16),child:LinearProgressIndicator()),
        if(_error!=null)Padding(padding:const EdgeInsets.only(top:13),child:studioCard(color:const Color(0xFFFFF5F4),child:Text(_error!,style:const TextStyle(color:Color(0xFFB54740),fontSize:12)))),
        if(_authorized&&!_busy)...[
          const SizedBox(height:16),studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Row(children:[const Icon(Icons.analytics_outlined,color:violet),const SizedBox(width:9),Expanded(child:Text(_section.label,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16))),studioTag('Read-only metrics')]),
            const Divider(height:24,color:border),
            _result==null?const Text('Choose a section and enter a new authenticator code to read its data.',style:TextStyle(color:muted)):_data(),
          ])),
        ],
      ],
      const SizedBox(height:26),const Text('Only the server can grant admin roles, audit access and change platform settings.',style:TextStyle(color:muted,fontSize:11)),
    ]);
    Widget nav()=>Container(width:265,color:Colors.white,padding:const EdgeInsets.fromLTRB(15,22,15,14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[const Icon(Icons.layers_rounded,color:violet,size:30),const SizedBox(width:8),const Text('reqviora',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:ink))]),
      const SizedBox(height:9),studioTag('ADMIN CONTROL CENTER'),const SizedBox(height:20),
      Expanded(child:ListView(children:[
        const Padding(padding:EdgeInsets.all(8),child:Text('OPERATIONS',style:TextStyle(fontSize:10,color:muted,letterSpacing:1.3,fontWeight:FontWeight.w800))),
        for(final section in AdminSection.values)Padding(padding:const EdgeInsets.only(bottom:4),child:ListTile(
          dense:true,selected:section==_section,selectedTileColor:const Color(0xFFF2EDFF),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(11)),leading:Icon(switch(section){AdminSection.overview=>Icons.grid_view_rounded,AdminSection.users=>Icons.people_outline,AdminSection.roles=>Icons.badge_outlined,AdminSection.projects=>Icons.folder_outlined,AdminSection.audit=>Icons.history_rounded,AdminSection.login=>Icons.security_outlined,AdminSection.report=>Icons.analytics_outlined,AdminSection.health=>Icons.monitor_heart_outlined},color:section==_section?violet:muted,size:18),title:Text(section.label,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),onTap:_authorized?()=>_select(section):null,
        )),
        const SizedBox(height:10),const Divider(color:border),
        const Padding(padding:EdgeInsets.all(8),child:Text('SPECIALIST MODULES',style:TextStyle(fontSize:10,color:muted,letterSpacing:1.3,fontWeight:FontWeight.w800))),
        for(final link in links)ListTile(dense:true,leading:Icon(link.$2,color:muted,size:18),title:Text(link.$1,style:const TextStyle(fontSize:12)),onTap:_authorized?()=>context.go(link.$3):null),
      ])),
      OutlinedButton.icon(onPressed:()=>context.go('/projects'),icon:const Icon(Icons.arrow_back),label:const Text('Return to workspace')),
    ]));
    return Scaffold(backgroundColor:canvas,appBar:MediaQuery.sizeOf(context).width>=1020?null:AppBar(title:Text(l10n.adminTitle),actions:[IconButton(onPressed:()=>context.go('/projects'),icon:const Icon(Icons.home_outlined))]),drawer:MediaQuery.sizeOf(context).width>=1020?null:Drawer(width:265,child:nav()),body:SafeArea(child:Row(children:[if(MediaQuery.sizeOf(context).width>=1020)nav(),Expanded(child:panel())])));
  }
}
