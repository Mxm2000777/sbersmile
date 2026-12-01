import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_router.dart';
import '../core/app_theme.dart';
import '../core/smile_stores.dart';
import '../widgets/smile_store_map.dart';

class StoresMapPage extends StatefulWidget {
  const StoresMapPage({super.key});

  @override
  State<StoresMapPage> createState() => _StoresMapPageState();
}

class _StoresMapPageState extends State<StoresMapPage> {
  SmileStore? _selected;

  @override
  Widget build(BuildContext context) {
    final supported =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return Theme(
      data: AppTheme.light,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Назад',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(Routes.home);
              }
            },
          ),
          title: const Text(
            'Где платить улыбкой',
            style: TextStyle(fontSize: 20),
          ),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Text(
                  smileStores.isEmpty
                      ? 'Якутск · Список магазинов пока пополняется'
                      : 'Якутск · Мест с оплатой улыбкой: ${smileStores.length}',
                  style: const TextStyle(color: HomeColors.textSecondary),
                ),
              ),
              Expanded(
                child: supported
                    ? SmileStoreMap(
                        stores: smileStores,
                        onSelected: (store) =>
                            setState(() => _selected = store),
                      )
                    : const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Карта доступна в приложении на Android и iOS.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
              ),
              if (_selected case final store?)
                Material(
                  color: Colors.white,
                  child: ListTile(
                    leading: const Icon(
                      Icons.storefront_outlined,
                      color: HomeColors.sberGreen,
                    ),
                    title: Text(store.name),
                    subtitle: Text('${store.address}\nЕсть оплата улыбкой'),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Закрыть карточку магазина',
                      onPressed: () => setState(() => _selected = null),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
