import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'attachments.dart';
import 'editor.dart';
import 'project_report.dart';
import 'recurring_contracts.dart';
import 'strings.dart';
import 'trades.dart';

Future<bool> confirmDeletion(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.t(title)),
        content: Text(dialogContext.t(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(dialogContext.t('delete')),
          ),
        ],
      ),
    ) ??
    false;

class ProjectsPage extends StatefulWidget {
  const ProjectsPage({
    super.key,
    required this.api,
    required this.canProvision,
    required this.expire,
    required this.signOut,
    required this.language,
  });

  final ConstructionApi api;
  final bool canProvision;
  final VoidCallback expire;
  final VoidCallback signOut;
  final ValueChanged<Locale> language;

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

mixin _RemotePage<T extends StatefulWidget, D> on State<T> {
  late Future<D> data = load();
  Future<D> fetch();
  VoidCallback get expire;

  Future<D> load() async {
    try {
      return await fetch();
    } on ApiException catch (error) {
      if (mounted && error.status == 401) expire();
      rethrow;
    }
  }

  Future<void> reload() async {
    final refreshed = load();
    setState(() {
      data = refreshed;
    });
    try {
      await refreshed;
    } catch (_) {
      // The FutureBuilder displays the failure.
    }
  }

  Widget content(Widget Function(D) loaded) => FutureBuilder<D>(
    future: data,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done &&
          !snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.t(errorKey(snapshot.error!)),
                  textAlign: TextAlign.center,
                ),
                TextButton(onPressed: reload, child: Text(context.t('retry'))),
              ],
            ),
          ),
        );
      }
      return loaded(snapshot.data as D);
    },
  );

  Widget list(List<Widget> children) => RefreshIndicator(
    onRefresh: reload,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: children,
    ),
  );
}

bool _isExpense(Json project) => project['kind'] == 'EXPENSE';

class _ProjectsPageState extends State<ProjectsPage>
    with _RemotePage<ProjectsPage, List<Json>> {
  @override
  VoidCallback get expire => widget.expire;

  @override
  Future<List<Json>> fetch() => widget.api.list(ConstructionApi.projects);

  Future<void> _project([Json? project]) async {
    final changed = await edit(
      context,
      title: project == null
          ? 'projectEntry'
          : (_isExpense(project) ? 'expenseProject' : 'project'),
      expire: expire,
      fields: [
        Field('name', value: project?['name'], max: 200),
        if (project == null)
          Field(
            'kind',
            value: 'CONSTRUCTION',
            options: {
              'CONSTRUCTION': context.t('project'),
              'EXPENSE': context.t('expenseProject'),
            },
          ),
        if (project == null)
          const Field(
            'currency',
            value: 'MAD',
            options: {'MAD': 'MAD', 'EUR': 'EUR'},
          ),
      ],
      save: (input) => widget.api.save(
        project == null ? ConstructionApi.projects : _projectPath(project),
        input,
        update: project != null,
      ),
    );
    if (changed && mounted) await reload();
  }

  Future<void> _account() async {
    final changed = await edit(
      context,
      title: 'account',
      expire: expire,
      account: true,
      fields: const [
        Field('username', max: 40, validate: validateUsername),
        Field('password', secret: true, max: 72, validate: validatePassword),
      ],
      save: widget.api.createAccount,
    );
    if (changed && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.t('accountCreated'))));
    }
  }

  Future<void> _requestAccountDeletion() async {
    bool opened = false;
    try {
      opened = await launchUrl(
        Uri.parse('https://api.markt.ma/api/public/hisabdar/delete-account'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // The platform may not have a browser installed.
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('deletionPageError'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Al-Konnache'),
      actions: [
        IconButton(
          tooltip: recurringText(context, 'contracts'),
          icon: const Icon(Icons.receipt_long_outlined),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => RecurringContractsPage(api: widget.api, expire: expire),
          )),
        ),
        LanguageMenu(widget.language),
        PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'account') {
              _account();
            } else if (value == 'deleteAccount') {
              _requestAccountDeletion();
            } else if (value == 'privacy') {
              launchUrl(
                Uri.parse('https://api.markt.ma/api/public/hisabdar/privacy'),
                mode: LaunchMode.externalApplication,
              );
            } else {
              widget.signOut();
            }
          },
          itemBuilder: (_) => [
            if (widget.canProvision)
              PopupMenuItem(
                value: 'account',
                child: Text(context.t('account')),
              ),
            PopupMenuItem(
              value: 'deleteAccount',
              child: Text(context.t('requestAccountDeletion')),
            ),
            PopupMenuItem(
              value: 'privacy',
              child: Text(context.t('privacyPolicy')),
            ),
            PopupMenuItem(value: 'logout', child: Text(context.t('logout'))),
          ],
        ),
      ],
    ),
    body: content(
      (projects) => list([
        for (final expense in [false, true]) ...[
          _OverviewSectionTitle(
            context.t(expense ? 'expenseProjects' : 'projects'),
          ),
          if (!projects.any((project) => _isExpense(project) == expense))
            _Empty(
              context.t(expense ? 'emptyExpenseProjects' : 'emptyProjects'),
            ),
          for (final project in projects.where((p) => _isExpense(p) == expense))
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                minVerticalPadding: 8,
                contentPadding: const EdgeInsetsDirectional.fromSTEB(
                  12, 0, 8, 0,
                ),
                leading: Icon(
                  expense
                      ? Icons.receipt_long_outlined
                      : Icons.home_work_outlined,
                  size: 21,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(
                  project['name'] as String,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                  ),
                ),
                subtitle: Text(
                  project['currency'] as String,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                trailing: project['access'] == 'VIEW'
                    ? const Icon(Icons.arrow_forward_ios, size: 16)
                    : IconButton(
                        tooltip: context.t('edit'),
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        onPressed: () => _project(project),
                      ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _ProjectPage(widget.api, project, expire),
                  ),
                ),
              ),
            ),
        ],
      ]),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _project,
      elevation: 0,
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Theme.of(context).colorScheme.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      icon: const Icon(Icons.add),
      label: Text(context.t('addProjectEntry')),
    ),
  );
}

const _balanceKeys = ['agreed', 'paid', 'remaining'];

String decimalText(Json data, String key) =>
    data['${key}Decimal'] as String? ?? (data[key] as num).toStringAsFixed(2);

BigInt minorUnits(Json data, String key) {
  final parts = decimalText(data, key).split('.');
  final fraction = parts.length == 1 ? '' : parts[1];
  return BigInt.parse(parts.first + fraction.padRight(2, '0'));
}

String _projectPath(Json project) =>
    '${ConstructionApi.projects}/${project['id']}';

class _ProjectPage extends StatefulWidget {
  const _ProjectPage(this.api, this.project, this.expire);
  final ConstructionApi api;
  final Json project;
  final VoidCallback expire;

  @override
  State<_ProjectPage> createState() => _ProjectPageState();
}

typedef _ProjectData = ({List<Json> contractors, List<Json> contracts});

class _ProjectPageState extends State<_ProjectPage>
    with _RemotePage<_ProjectPage, _ProjectData> {
  bool get _canEdit => widget.project['access'] != 'VIEW';
  bool get _expense => _isExpense(widget.project);
  String get _provider => _expense ? 'expenseProvider' : 'contractor';
  String get _items => _expense ? 'expenseItems' : 'contracts';
  String get _emptyItems => _expense ? 'emptyExpenseItems' : 'emptyContracts';

  int _tab = 0;
  bool _exporting = false;

  String get _path => _projectPath(widget.project);
  String get _currency => widget.project['currency'] as String;
  @override
  VoidCallback get expire => widget.expire;

  @override
  Future<_ProjectData> fetch() async {
    final result = await Future.wait([
      widget.api.list('$_path/contractors'),
      widget.api.list('$_path/contracts'),
    ]);
    return (contractors: result[0], contracts: result[1]);
  }

  Future<void> _exportPdf() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final current = await fetch();
      if (!mounted) return;
      final language = Localizations.localeOf(context).languageCode;
      final labels = {
        for (final key in [
          'projectReport',
          'reportDate',
          ..._balanceKeys,
        ])
          key: context.t(key),
        'contracts': context.t(_items),
        'emptyContracts': context.t(_emptyItems),
      };
      final totals = {
        for (final key in _balanceKeys)
          key: context.money(
            current.contracts.fold<BigInt>(
              BigInt.zero,
              (sum, contract) =>
                  sum + minorUnits(contract['balance'] as Json, key),
            ),
            _currency,
          ),
      };
      final contractors = {
        for (final person in current.contractors)
          person['id']: person['name'] as String,
      };
      final entries = [
        for (final contract in current.contracts)
          ReportContract(
            title: contract['title'] as String,
            contractor: contractors[contract['contractorId']] ?? '',
            agreed: context.money(
              minorUnits(contract['balance'] as Json, 'agreed'),
              _currency,
            ),
            paid: context.money(
              minorUnits(contract['balance'] as Json, 'paid'),
              _currency,
            ),
            remaining: context.money(
              minorUnits(contract['balance'] as Json, 'remaining'),
              _currency,
            ),
          ),
      ];
      final bytes = await buildProjectReport(
        projectName: widget.project['name'] as String,
        locale: language,
        generatedAt: DateTime.now(),
        labels: labels,
        totals: totals,
        contracts: entries,
      );
      if (!mounted) return;
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'HisabDar-Projekt-${widget.project['id']}.pdf',
      );
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.status == 401) {
        expire();
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.t('reportExportError'))));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _contractor([Json? item]) async {
    final changed = await edit(
      context,
      title: _provider,
      expire: expire,
      fields: [
        Field(
          'name',
          value: item?['name'],
          max: 200,
          providerPicker: _expense,
        ),
        if (!_expense)
          Field('trade', value: item?['trade'], max: 100, optional: true),
        Field(
          'phone',
          value: item?['phone'],
          max: 40,
          optional: true,
          keyboard: TextInputType.phone,
        ),
      ],
      save: (input) => widget.api.save(
        item == null
            ? '$_path/contractors'
            : '$_path/contractors/${item['id']}',
        input,
        update: item != null,
      ),
    );
    if (changed && mounted) await reload();
  }

  Future<void> _contract(List<Json> contractors, [Json? item]) async {
    if (contractors.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.t(_expense ? 'needExpenseProvider' : 'needContractor'))));
      return;
    }
    final changed = await edit(
      context,
      title: _expense ? 'expenseItem' : 'contract',
      expire: expire,
      fields: [
        Field('title', value: item?['title'], max: 200),
        Field(
          'contractorId',
          label: _provider,
          value:
              item?['contractorId'] ??
              (contractors.length == 1 ? contractors.first['id'] : null),
          options: {
            for (final person in contractors)
              person['id'] as Object: person['name'] as String,
          },
        ),
        amountField(
          'agreedAmount',
          label: 'agreed',
          value: item == null
              ? null
              : decimalText(item['balance'] as Json, 'agreed'),
        ),
      ],
      save: (input) {
        input['agreedAmount'] = decimalInput(input['agreedAmount'] as String);
        return widget.api.save(
          item == null ? '$_path/contracts' : '$_path/contracts/${item['id']}',
          input,
          update: item != null,
        );
      },
    );
    if (changed && mounted) await reload();
  }

  Future<void> _deleteContract(Json contract) async {
    if (!await confirmDeletion(
          context,
          'deleteContractTitle',
          'deleteContractMessage',
        ) ||
        !mounted) {
      return;
    }
    try {
      await widget.api.delete('$_path/contracts/${contract['id']}');
      if (mounted) await reload();
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.status == 401) {
        expire();
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(
              error is ApiException && error.status == 409
                  ? 'deleteBlocked'
                  : 'deleteError',
            ),
          ),
        ),
      );
      await reload();
    }
  }

  Future<void> _addPayment(Json contract) async {
    final changed = await _editPayment(
      context,
      widget.api,
      '$_path/contracts/${contract['id']}/payments',
      expire,
    );
    if (changed && mounted) await reload();
  }

  Widget _contractTile(Json item, List<Json> contractors) {
    final person = contractors
        .where((person) => person['id'] == item['contractorId'])
        .firstOrNull;
    final balance = item['balance'] as Json;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(item['title'] as String),
            isThreeLine: true,
            subtitle: Text(
              [
                if (person != null) person['name'] as String,
                '${context.t('paid')}: ${context.money(minorUnits(balance, 'paid'), _currency)}',
                '${context.t('remaining')}: ${context.money(minorUnits(balance, 'remaining'), _currency)}',
              ].join('\n'),
            ),
            trailing: !_canEdit
                ? null
                : PopupMenuButton<String>(
                    tooltip: context.t('edit'),
                    onSelected: (action) => action == 'edit'
                        ? _contract(contractors, item)
                        : _deleteContract(item),
                    itemBuilder: (menuContext) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(menuContext.t('edit')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(menuContext.t('delete')),
                      ),
                    ],
                  ),
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => _PaymentsPage(
                    widget.api,
                    _path,
                    item,
                    _currency,
                    expire,
                    _canEdit,
                  ),
                ),
              );
              if (mounted) await reload();
            },
          ),
          if (_canEdit && minorUnits(balance, 'remaining') > BigInt.zero)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 8),
              child: TextButton.icon(
                onPressed: () => _addPayment(item),
                icon: const Icon(Icons.add),
                label: Text(context.t('addPayment')),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.project['name'] as String),
      actions: [
        IconButton(
          tooltip: context.t('shareProjectPdf'),
          icon: _exporting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.picture_as_pdf_outlined),
          onPressed: _exporting ? null : _exportPdf,
        ),
        if (widget.project['access'] == 'OWNER')
          IconButton(
            tooltip: context.t('shareProject'),
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    _SharesPage(widget.api, '$_path/shares', expire),
              ),
            ),
          ),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() => _tab = index),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.description_outlined),
          label: context.t(_items),
        ),
        NavigationDestination(
          icon: const Icon(Icons.groups_outlined),
          label: context.t(_expense ? 'expenseProviders' : 'contractors'),
        ),
      ],
    ),
    body: content((result) {
      final contractors = result.contractors;
      final contracts = result.contracts;
      if (_tab == 1) {
        return list([
          _SectionTitle(
            context.t('contractors'),
            add: _canEdit ? _contractor : null,
          ),
          if (contractors.isEmpty) _Empty(context.t(_expense ? 'emptyExpenseProviders' : 'emptyContractors')),
          for (final person in contractors)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(person['name'] as String),
                subtitle: Text(
                  [
                    tradeLabel(context, person['trade'] as String?),
                    person['phone'],
                  ].whereType<String>().where((s) => s.isNotEmpty).join('\n'),
                ),
                trailing: !_canEdit
                    ? null
                    : IconButton(
                        tooltip: context.t('edit'),
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _contractor(person),
                      ),
              ),
            ),
        ]);
      }
      return list([
        if (contracts.isNotEmpty)
          _BalanceCard(_currency, {
            for (final key in _balanceKeys)
              key: contracts.fold<BigInt>(
                BigInt.zero,
                (total, contract) =>
                    total + minorUnits(contract['balance'] as Json, key),
              ),
          }),
        _SectionTitle(
          context.t(_items),
          add: _canEdit ? () => _contract(contractors) : null,
        ),
        if (contracts.isEmpty) _Empty(context.t(_emptyItems)),
        for (final contract in contracts) _contractTile(contract, contractors),
      ]);
    }),
  );
}

Future<bool> _editPayment(
  BuildContext context,
  ConstructionApi api,
  String path,
  VoidCallback expire,
) => edit(
  context,
  title: 'addPayment',
  expire: expire,
  fields: [
    amountField('amount', positive: true),
    Field('paidOn', value: DateTime.now(), date: true),
    Field(
      'method',
      value: 'CASH',
      options: {
        for (final method in ['CASH', 'TRANSFER', 'OTHER'])
          method: context.t(method),
      },
    ),
    const Field('note', max: 500, optional: true),
  ],
  save: (input) {
    input['amount'] = decimalInput(input['amount'] as String);
    final date = input['paidOn'] as DateTime;
    input['paidOn'] = date.toIso8601String().split('T').first;
    return api.save(path, input);
  },
);

typedef _PaymentData = ({Json contract, List<Json> payments});

class _PaymentsPage extends StatefulWidget {
  const _PaymentsPage(
    this.api,
    this.projectPath,
    this.contract,
    this.currency,
    this.expire,
    this.canEdit,
  );

  final bool canEdit;
  final ConstructionApi api;
  final String projectPath;
  final Json contract;
  final String currency;
  final VoidCallback expire;

  @override
  State<_PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<_PaymentsPage>
    with _RemotePage<_PaymentsPage, _PaymentData> {
  String get _path =>
      '${widget.projectPath}/contracts/${widget.contract['id']}/payments';

  @override
  VoidCallback get expire => widget.expire;

  @override
  Future<_PaymentData> fetch() async {
    final results = await Future.wait([
      widget.api.list('${widget.projectPath}/contracts'),
      widget.api.list(_path),
    ]);
    return (
      contract: results[0].firstWhere(
        (item) => item['id'] == widget.contract['id'],
      ),
      payments: results[1],
    );
  }

  Future<void> _payment() async {
    final changed = await _editPayment(context, widget.api, _path, expire);
    if (changed && mounted) await reload();
  }

  void _attachments([Json? payment]) {
    final contractPath =
        '${widget.projectPath}/contracts/${widget.contract['id']}';
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AttachmentsPage(
          api: widget.api,
          path: '$contractPath/attachments',
          paymentId: payment?['id'] as int?,
          canEdit: widget.canEdit,
          expire: expire,
        ),
      ),
    );
  }

  Future<void> _deletePayment(Json payment) async {
    if (!await confirmDeletion(
          context,
          'deletePaymentTitle',
          'deletePaymentMessage',
        ) ||
        !mounted) {
      return;
    }
    try {
      await widget.api.delete('$_path/${payment['id']}');
      if (mounted) await reload();
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.status == 401) {
        expire();
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(
              error is ApiException && error.status == 409
                  ? 'deletePaymentBlocked'
                  : 'deleteError',
            ),
          ),
        ),
      );
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.contract['title'] as String)),
    body: content((result) {
      final balance = result.contract['balance'] as Json;
      return list([
        _BalanceCard(widget.currency, {
          for (final key in _balanceKeys) key: minorUnits(balance, key),
        }),
        Card(
          child: ListTile(
            leading: const Icon(Icons.attach_file),
            title: Text(context.t('contractAttachments')),
            onTap: _attachments,
          ),
        ),
        _SectionTitle(
          context.t('payments'),
          add: widget.canEdit && minorUnits(balance, 'remaining') > BigInt.zero
              ? _payment
              : null,
        ),
        if (result.payments.isEmpty) _Empty(context.t('emptyPayments')),
        for (final payment in result.payments)
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              onTap: () => _attachments(payment),
              trailing: widget.canEdit
                  ? PopupMenuButton<String>(
                      onSelected: (action) => action == 'files'
                          ? _attachments(payment)
                          : _deletePayment(payment),
                      itemBuilder: (menuContext) => [
                        PopupMenuItem(
                          value: 'files',
                          child: Text(menuContext.t('attachments')),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(menuContext.t('delete')),
                        ),
                      ],
                    )
                  : const Icon(Icons.attach_file),
              title: Text(
                context.money(minorUnits(payment, 'amount'), widget.currency),
              ),
              subtitle: Text(
                [
                  MaterialLocalizations.of(context).formatMediumDate(
                    DateTime.parse(payment['paidOn'] as String),
                  ),
                  context.t(payment['method'] as String),
                  if (payment['note'] case final String note
                      when note.isNotEmpty)
                    note,
                ].join(' · '),
              ),
            ),
          ),
      ]);
    }),
  );
}

class _OverviewSectionTitle extends StatelessWidget {
  const _OverviewSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: Row(
        children: [
          Flexible(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(child: Divider(color: Color(0xffcedef1))),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.add});
  final String title;
  final VoidCallback? add;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (add != null)
          IconButton.filledTonal(
            tooltip: context.t('add'),
            onPressed: add,
            icon: const Icon(Icons.add),
          ),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(message, textAlign: TextAlign.center),
  );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard(this.currency, this.balance);
  final String currency;
  final Map<String, BigInt> balance;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.primary,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (final key in _balanceKeys)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t(key),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      context.money(balance[key]!, currency),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: key == 'remaining'
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _SharesPage extends StatefulWidget {
  const _SharesPage(this.api, this.path, this.expire);

  final ConstructionApi api;
  final String path;
  final VoidCallback expire;

  @override
  State<_SharesPage> createState() => _SharesPageState();
}

class _SharesPageState extends State<_SharesPage>
    with _RemotePage<_SharesPage, List<Json>> {
  @override
  VoidCallback get expire => widget.expire;

  @override
  Future<List<Json>> fetch() => widget.api.list(widget.path);

  Future<void> _share([Json? entry]) async {
    final changed = await edit(
      context,
      title: 'shareProject',
      expire: expire,
      fields: [
        if (entry == null)
          const Field('username', max: 40, validate: validateUsername),
        Field(
          'access',
          value: entry?['access'] ?? 'VIEW',
          options: {
            'VIEW': context.t('accessView'),
            'EDIT': context.t('accessEdit'),
            if (entry != null) 'REMOVE': context.t('accessRemove'),
          },
        ),
      ],
      save: (input) => widget.api.save(widget.path, {
        ...input,
        if (entry != null) 'username': entry['username'],
      }, update: true),
    );
    if (changed && mounted) await reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.t('shareProject'))),
    body: content(
      (shares) => list([
        _SectionTitle(context.t('access'), add: _share),
        if (shares.isEmpty) _Empty(context.t('noShares')),
        for (final share in shares)
          ListTile(
            title: Text(share['username'] as String),
            subtitle: Text(
              context.t(
                share['access'] == 'EDIT' ? 'accessEdit' : 'accessView',
              ),
            ),
            trailing: IconButton(
              tooltip: context.t('edit'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _share(share),
            ),
          ),
      ]),
    ),
  );
}
