import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:mangayomi/modules/widgets/tv_row_button.dart';
import 'package:mangayomi/utils/platform_utils.dart';

class ListTileWidget extends StatelessWidget {
  final VoidCallback onTap;
  final String title;
  final IconData icon;
  final String? subtitle;
  final Widget? trailing;

  /// Claim focus on first build. Set on the first row of a pushed menu (the
  /// settings hub, etc.) so the remote has a starting point instead of being
  /// stranded on a screen with no established focus.
  final bool autofocus;
  const ListTileWidget({
    super.key,
    required this.onTap,
    required this.title,
    required this.icon,
    this.subtitle,
    this.trailing,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    // On TV, a plain menu row gets the same lit band and accent focus as the
    // Browse / Updates / History lists, so settings and the other menus read
    // like the rest of the TV UI. Rows with an interactive trailing (a toggle)
    // keep the plain tile so that control stays reachable.
    if (isTv && trailing == null) {
      return TvListRow(
        children: [
          Expanded(
            child: TvRowButton(
              autofocus: autofocus,
              onTap: onTap,
              child: ListTile(
                leading: SizedBox(
                  height: 40,
                  child: Icon(icon, color: context.shiori.color.accentInk),
                ),
                title: Text(title),
                subtitle: subtitle != null
                    ? Text(subtitle!, style: context.shiori.caption)
                    : null,
              ),
            ),
          ),
        ],
      );
    }
    if (aniyomiUi) {
      final scheme = Theme.of(context).colorScheme;
      return InkWell(
        autofocus: autofocus,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
                child: Icon(icon, size: 24, color: scheme.primary),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: (Theme.of(context).textTheme.titleLarge ??
                                  // shiori: Aniyomi's own value, for its desktop look
                                  const TextStyle(fontSize: 16))
                              .copyWith(
                                // shiori: Aniyomi's own value, for its desktop look
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: scheme.onSurface,
                              ),
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            subtitle!,
                            maxLines: 10,
                            overflow: TextOverflow.ellipsis,
                            style: (Theme.of(context).textTheme.bodySmall ??
                                    // shiori: Aniyomi's own value, for its desktop look
                                    const TextStyle(fontSize: 12))
                                .copyWith(
                                  color: scheme.onSurface.withValues(
                                    alpha: 0.78,
                                  ),
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 16),
                  child: trailing,
                ),
            ],
          ),
        ),
      );
    }
    return ListTile(
      autofocus: autofocus,
      onTap: onTap,
      leading: SizedBox(
        height: 40,
        child: Icon(icon, color: context.shiori.color.accentInk),
      ),
      title: Text(
        title,
        style: context.shiori.aniyomi
            // shiori: Aniyomi's own value, for its desktop look
            ? context.shiori.text.row.copyWith(fontSize: 16, letterSpacing: 0)
            : null,
      ),
      subtitle: subtitle != null
          ? Text(subtitle!, style: context.shiori.caption)
          : null,
      trailing: trailing,
    );
  }
}
