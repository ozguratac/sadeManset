import 'package:flutter/material.dart';

import '../theme.dart';

class NavItem {
  const NavItem(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Koyu alt gezinme çubuğu (5 sekme).
class AppNav extends StatelessWidget {
  const AppNav({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<NavItem> items;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.nav,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: <Widget>[
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    label: items[i].label,
                    child: InkWell(
                      onTap: () => onSelected(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            items[i].icon,
                            size: 22,
                            color: i == selected
                                ? Colors.white
                                : AppColors.navInactive,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: i == selected
                                  ? Colors.white
                                  : AppColors.navInactive,
                            ),
                          ),
                        ],
                      ),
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
