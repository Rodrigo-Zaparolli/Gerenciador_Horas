part of '../tabela_projetos_widget.dart';

/// Original editor panel; draft ownership remains with the editor session.
extension _WorkStages on _ProjectWorkEditorSession {
  Widget _buildWorkStages(
      {required void Function(void Function()) setDialogState}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CoresTelas.fundoModalSecundario,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CoresApp.bordaSuave,
        ),
      ),
      child: tempSubTasks.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Text(
                  'Este projeto não possui etapas cadastradas.',
                  style: TextStyle(
                    color: CoresApp.textoSecundario,
                    fontSize: 12,
                  ),
                ),
              ),
            )
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: tempSubTasks.length,
              separatorBuilder: (_, __) => const SizedBox(
                height: 10,
              ),
              itemBuilder: (context, index) {
                final sub = tempSubTasks[index];

                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: CoresTelas.campoFormulario,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: CoresApp.bordaSuave,
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 60,
                        child: TextFormField(
                          initialValue: sub.subId,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: CoresApp.destaque,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          decoration: _dialogInputDecoration(
                            label: 'Nº',
                          ),
                          onChanged: (value) {
                            sub.subId = value.trim();
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 4,
                        child: TextFormField(
                          initialValue: sub.stage,
                          style: TextStyle(
                            color: CoresApp.textoPrincipal,
                            fontSize: 12,
                          ),
                          decoration: _dialogInputDecoration(
                            label: 'Nome da Etapa',
                          ),
                          onChanged: (val) {
                            sub.stage = val;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),

                      // DATA INÍCIO
                      Expanded(
                        flex: 3,
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: sub.startDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                              locale: const Locale(
                                'pt',
                                'BR',
                              ),
                              builder: (
                                BuildContext context,
                                Widget? child,
                              ) {
                                AppAppearance.watch(context);

                                return Theme(
                                  data: ThemeData.dark().copyWith(
                                    colorScheme: ColorScheme.dark(
                                      primary: CoresApp.destaque,
                                      onPrimary: Colors.black,
                                      surface: CoresTelas.fundoModal,
                                      onSurface: CoresApp.textoPrincipal,
                                    ),
                                    dialogTheme: DialogThemeData(
                                        backgroundColor: CoresTelas.fundoModal),
                                  ),
                                  child: Localizations.override(
                                    context: context,
                                    locale: const Locale(
                                      'pt',
                                      'BR',
                                    ),
                                    child: child!,
                                  ),
                                );
                              },
                            );

                            if (picked != null) {
                              setDialogState(
                                () {
                                  sub.startDate = picked;
                                  sub.planStart = picked;
                                },
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: CoresTelas.fundoModalSecundario,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: CoresApp.bordaSuave,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Início: ${_formatDate(sub.startDate)}',
                                  style: TextStyle(
                                    color: CoresApp.textoPrincipal,
                                    fontSize: 11,
                                  ),
                                ),
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 14,
                                  color: CoresApp.destaque,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      // DATA FINAL
                      Expanded(
                        flex: 3,
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: sub.planEnd ?? sub.startDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                              locale: const Locale(
                                'pt',
                                'BR',
                              ),
                              builder: (
                                BuildContext context,
                                Widget? child,
                              ) {
                                AppAppearance.watch(context);

                                return Theme(
                                  data: ThemeData.dark().copyWith(
                                    colorScheme: ColorScheme.dark(
                                      primary: CoresApp.destaque,
                                      onPrimary: Colors.black,
                                      surface: CoresTelas.fundoModal,
                                      onSurface: CoresApp.textoPrincipal,
                                    ),
                                    dialogTheme: DialogThemeData(
                                        backgroundColor: CoresTelas.fundoModal),
                                  ),
                                  child: Localizations.override(
                                    context: context,
                                    locale: const Locale(
                                      'pt',
                                      'BR',
                                    ),
                                    child: child!,
                                  ),
                                );
                              },
                            );

                            if (picked != null) {
                              setDialogState(
                                () {
                                  sub.planEnd = picked;
                                },
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: CoresTelas.fundoModalSecundario,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: CoresApp.bordaSuave,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Fim: ${sub.planEnd != null ? _formatDate(sub.planEnd!) : '-'}',
                                  style: TextStyle(
                                    color: CoresApp.textoPrincipal,
                                    fontSize: 11,
                                  ),
                                ),
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 14,
                                  color: CoresApp.destaque,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      // ========================================
                      // FASE PARA ENVIO AO E-DESK
                      // ========================================
                      //
                      // Selecione uma ou várias fases para o envio.
                      Tooltip(
                        message: 'Selecionar esta fase para enviar ao E-Desk',
                        child: SizedBox(
                          width: 44,
                          child: Checkbox(
                            value: fasesSelecionadasEdesk.contains(index),
                            activeColor: Colors.blueAccent,
                            onChanged: atualizandoFasesEdesk
                                ? null
                                : (value) {
                                    setDialogState(() {
                                      if (value == true) {
                                        fasesSelecionadasEdesk.add(index);
                                      } else {
                                        fasesSelecionadasEdesk.remove(index);
                                      }
                                    });
                                  },
                          ),
                        ),
                      ),

                      const SizedBox(width: 4),

                      // HORAS
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: subHoursControllers[index],
                          keyboardType: TextInputType.text,
                          inputFormatters: [
                            HoraInputFormatter(),
                          ],
                          style: TextStyle(
                            color: CoresApp.textoPrincipal,
                            fontSize: 12,
                          ),
                          decoration: _dialogInputDecoration(
                            label: 'Horas',
                          ),
                          onChanged: (_) {
                            setDialogState(() {});
                          },
                        ),
                      ),

                      const SizedBox(width: 8),

                      // TIPO HORAS
                      Expanded(
                        flex: 3,
                        child: InputDecorator(
                          decoration: _dialogInputDecoration(
                            label: 'Tipo de Horas',
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _tiposHsOpcoes.contains(
                                sub.hourType,
                              )
                                  ? sub.hourType
                                  : _tiposHsOpcoes.first,
                              dropdownColor: CoresApp.superficie,
                              isDense: true,
                              isExpanded: true,
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                              ),
                              icon: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: CoresApp.textoSecundario,
                                size: 16,
                              ),
                              items: _tiposHsOpcoes.map(
                                (tipo) {
                                  return DropdownMenuItem<String>(
                                    value: tipo,
                                    child: Text(
                                      tipo,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                },
                              ).toList(),
                              onChanged: (newValue) {
                                if (newValue != null) {
                                  setDialogState(
                                    () {
                                      sub.hourType = newValue;
                                    },
                                  );
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
