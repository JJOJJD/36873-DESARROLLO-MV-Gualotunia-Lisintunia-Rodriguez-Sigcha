import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/notifications_sheet.dart';
import 'admin/admin_products_tab.dart';
import 'admin/admin_sales_tab.dart';
import 'auth/auth_screen.dart';
import 'client/client_cart_tab.dart';
import 'client/client_catalog_tab.dart';
import 'client/client_orders_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _clientTabIndex = 0;
  int _adminTabIndex = 0;

  void _openNotifications() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (_) => const NotificationsSheet(),
    );
  }

  Future<void> _switchRoleWithLogin(bool currentlyAdmin) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          canPop: true,
          initialRoleHint: currentlyAdmin ? UserRoles.client : UserRoles.admin,
        ),
      ),
    );

    if (changed == true && mounted) {
      final user = AuthService.instance.currentUser;
      if (user != null) {
        setState(() {
          _clientTabIndex = 0;
          _adminTabIndex = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Sesión iniciada como ${user.name} (${user.roleLabel})',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = CartService.instance;
    final auth = AuthService.instance;
    final notifications = NotificationService.instance;

    return ListenableBuilder(
      listenable: Listenable.merge([cart, auth, notifications]),
      builder: (context, _) {
        final user = auth.currentUser;
        final isAdmin = auth.isAdmin;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Icon(
                    isAdmin
                        ? Icons.admin_panel_settings_rounded
                        : Icons.phone_iphone_rounded,
                    size: 20,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAdmin ? 'Panel Admin' : 'TechCell Store',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (user != null)
                        Text(
                          '${user.name} • ${user.roleLabel}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _switchRoleWithLogin(isAdmin),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.soft,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.swap_horiz_rounded,
                          size: 16,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isAdmin ? 'Admin' : 'Cliente',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Notificaciones',
                onPressed: _openNotifications,
                icon: Badge(
                  isLabelVisible: notifications.unreadCount > 0,
                  label: Text('${notifications.unreadCount}'),
                  child: const Icon(Icons.notifications_outlined),
                ),
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                onPressed: () => auth.logout(),
                icon: const Icon(Icons.logout_rounded, size: 20),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppColors.border),
            ),
          ),
          body: isAdmin
              ? IndexedStack(
                  index: _adminTabIndex,
                  children: const [
                    AdminSalesTab(),
                    AdminProductsTab(),
                  ],
                )
              : IndexedStack(
                  index: _clientTabIndex,
                  children: [
                    ClientCatalogTab(
                      onGoToCart: () => setState(() => _clientTabIndex = 1),
                    ),
                    ClientCartTab(
                      onGoToCatalog: () => setState(() => _clientTabIndex = 0),
                      onOrderCompleted: () =>
                          setState(() => _clientTabIndex = 2),
                    ),
                    const ClientOrdersTab(),
                  ],
                ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              border: const Border(top: BorderSide(color: AppColors.border)),
              boxShadow: AppShadows.soft,
            ),
            child: isAdmin
                ? NavigationBar(
                    selectedIndex: _adminTabIndex,
                    onDestinationSelected: (i) =>
                        setState(() => _adminTabIndex = i),
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.analytics_outlined),
                        selectedIcon: Icon(Icons.analytics_rounded),
                        label: 'Ventas',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.inventory_2_outlined),
                        selectedIcon: Icon(Icons.inventory_2_rounded),
                        label: 'Productos',
                      ),
                    ],
                  )
                : NavigationBar(
                    selectedIndex: _clientTabIndex,
                    onDestinationSelected: (i) =>
                        setState(() => _clientTabIndex = i),
                    destinations: [
                      const NavigationDestination(
                        icon: Icon(Icons.storefront_outlined),
                        selectedIcon: Icon(Icons.storefront_rounded),
                        label: 'Tienda',
                      ),
                      NavigationDestination(
                        icon: Badge(
                          isLabelVisible: cart.totalCount > 0,
                          label: Text('${cart.totalCount}'),
                          child: const Icon(Icons.shopping_cart_outlined),
                        ),
                        selectedIcon: Badge(
                          isLabelVisible: cart.totalCount > 0,
                          label: Text('${cart.totalCount}'),
                          child: const Icon(Icons.shopping_cart_rounded),
                        ),
                        label: 'Carrito',
                      ),
                      const NavigationDestination(
                        icon: Icon(Icons.receipt_long_outlined),
                        selectedIcon: Icon(Icons.receipt_long_rounded),
                        label: 'Mis Compras',
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
