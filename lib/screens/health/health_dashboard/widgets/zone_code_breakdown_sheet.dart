import 'package:di_cqur/core/utils/app_exports.dart';

class ZoneCodeStatus {
  final int zoneNumber;
  final String charCode;
  final String statusName;
  final Color color;
  final IconData icon;

  const ZoneCodeStatus({
    required this.zoneNumber,
    required this.charCode,
    required this.statusName,
    required this.color,
    required this.icon,
  });
}

List<ZoneCodeStatus> parseZoneCodeString(String code) {
  final clean = code.trim().replaceAll(' ', '').toUpperCase();
  final List<ZoneCodeStatus> result = [];

  for (int i = 0; i < clean.length; i++) {
    final char = clean[i];
    final zoneNum = i + 1;

    String statusName = 'Normal';
    Color color = Colors.green;
    IconData icon = Icons.check_circle_rounded;

    if (char == 'F') {
      statusName = 'Fire Alert';
      color = Colors.redAccent;
      icon = Icons.local_fire_department_rounded;
    } else if (char == 'S') {
      statusName = 'Short Alert';
      color = Colors.redAccent;
      icon = Icons.flash_on_rounded;
    } else if (char == 'I') {
      statusName = 'Isolate Alert';
      color = Colors.orangeAccent;
      icon = Icons.phonelink_erase_rounded;
    }

    result.add(ZoneCodeStatus(
      zoneNumber: zoneNum,
      charCode: char,
      statusName: statusName,
      color: color,
      icon: icon,
    ));
  }

  return result;
}

Future<void> showZoneCodeBreakdownSheet({
  required BuildContext context,
  required String title,
  required String codeString,
}) async {
  await CustomBottomSheet.show<void>(
    context: context,
    child: _ZoneCodeBreakdownContent(
      title: title,
      codeString: codeString,
    ),
  );
}

class _ZoneCodeBreakdownContent extends StatelessWidget {
  final String title;
  final String codeString;

  const _ZoneCodeBreakdownContent({
    required this.title,
    required this.codeString,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final items = parseZoneCodeString(codeString);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: CommonContainer(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: colors.onSurfaceVariant.commonOpacity(0.25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Row(
          children: [
            CommonContainer(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.primary.commonOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                title.contains('Wired') ? Icons.cable_rounded : Icons.sensors_rounded,
                color: colors.primary,
                size: 24,
              ),
            ),
            14.horizontalSpace,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: colors.onSurface,
                    ),
                  ),
                  2.verticalSpace,
                  Text(
                    '${items.length} Zones Status Snapshot ($codeString)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        18.verticalSpace,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildLegendPill('N', 'Normal', Colors.green),
            _buildLegendPill('F', 'Fire', Colors.redAccent),
            _buildLegendPill('I', 'Isolate', Colors.orangeAccent),
            _buildLegendPill('S', 'Short', Colors.redAccent),
          ],
        ),
        16.verticalSpace,
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.45,
          ),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const BouncingScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];

              return CommonContainer(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: item.color.commonOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: item.color.commonOpacity(0.35),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    CommonContainer(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: item.color.commonOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        item.icon,
                        color: item.color,
                        size: 18,
                      ),
                    ),
                    10.horizontalSpace,
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Zone ${item.zoneNumber}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: colors.onSurface,
                            ),
                          ),
                          2.verticalSpace,
                          Row(
                            children: [
                              CommonContainer(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: item.color.commonOpacity(0.20),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  item.charCode,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10,
                                    color: item.color,
                                  ),
                                ),
                              ),
                              5.horizontalSpace,
                              Expanded(
                                child: Text(
                                  item.statusName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: item.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        16.verticalSpace,
      ],
    );
  }

  Widget _buildLegendPill(String code, String name, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CommonContainer(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color.commonOpacity(0.15),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.2),
          ),
          child: Center(
            child: Text(
              code,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
        ),
        4.horizontalSpace,
        Text(
          name,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
