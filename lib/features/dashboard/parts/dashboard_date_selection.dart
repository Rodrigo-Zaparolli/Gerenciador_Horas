part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardDateSelection on _DashboardScreenState {
  Future<DateTime?> _selectCustomDate(DateTime initialDate) async {
    int day = initialDate.day;
    int month = initialDate.month;
    int year = initialDate.year;

    return showDialog<DateTime>(
      context: context,
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            AppAppearance.watch(context);
            return AlertDialog(
              backgroundColor: AppPalette.field,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: AppPalette.text.withValues(alpha: 0.16),
                ),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    color: Color(0xFF35D27F),
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Selecionar Data',
                    style: TextStyle(
                      color: AppPalette.text,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 300,
                height: 110,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildDateDropdown(
                      label: 'Dia',
                      value: day,
                      values: List.generate(31, (index) => index + 1),
                      onChanged: (value) {
                        if (value != null) {
                          setStateDialog(() => day = value);
                        }
                      },
                      padLeft: true,
                    ),
                    Text(
                      '/',
                      style: TextStyle(
                        color: AppPalette.text,
                        fontSize: 20,
                      ),
                    ),
                    _buildDateDropdown(
                      label: 'Mês',
                      value: month,
                      values: List.generate(12, (index) => index + 1),
                      onChanged: (value) {
                        if (value != null) {
                          setStateDialog(() => month = value);
                        }
                      },
                      padLeft: true,
                    ),
                    Text(
                      '/',
                      style: TextStyle(
                        color: AppPalette.text,
                        fontSize: 20,
                      ),
                    ),
                    _buildDateDropdown(
                      label: 'Ano',
                      value: year,
                      values: List.generate(11, (index) => 2020 + index),
                      onChanged: (value) {
                        if (value != null) {
                          setStateDialog(() => year = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                  child: Text(
                    'Cancelar',
                    style: TextStyle(
                      color: AppPalette.secondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF35D27F),
                    foregroundColor:
                        AppPalette.foregroundOn(const Color(0xFF35D27F)),
                  ),
                  onPressed: () {
                    final novaData = DateTime(
                      year,
                      month,
                      day,
                    );

                    Navigator.of(dialogContext).pop(novaData);
                  },
                  child: const Text(
                    'Confirmar',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDateDropdown({
    required String label,
    required int value,
    required List<int> values,
    required ValueChanged<int?> onChanged,
    bool padLeft = false,
  }) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          DropdownButton<int>(
            value: value,
            dropdownColor: AppPalette.field,
            style: TextStyle(
              color: AppPalette.text,
              fontSize: 16,
            ),
            items: values.map((item) {
              return DropdownMenuItem<int>(
                value: item,
                child: Text(
                  padLeft ? item.toString().padLeft(2, '0') : item.toString(),
                ),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
