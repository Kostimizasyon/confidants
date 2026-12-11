import 'package:confidants/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data_models/chat_message.dart';
import '../../services/ai_service.dart';
import '../../services/ollama_service.dart';
import '../../services/preferences_service.dart';
import '../settings_page/settings_page.dart';
import '../theme/app_colors.dart';
import '../util/custom_app_bar.dart';
import '../util/l10n_extensions.dart';
import '../util/proteinbar.dart';
import 'util/chat_bubble.dart';
import 'util/chat_input_bar.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final PreferencesService _prefs = PreferencesService.instance;
  final AiService _aiService = AiService.instance;
  final OllamaService _ollama = OllamaService.instance;
  final ScrollController _scrollController = ScrollController();

  final List<ChatMessage> _messages = [];
  bool _isGenerating = false;
  int _indexedChunks = 0;

  @override
  void initState() {
    super.initState();
    _ollama.syncInstalledModels();
    _refreshChunkCount();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _refreshChunkCount() async {
    try {
      final count = await _aiService.getIndexedChunkCount();
      if (!mounted) return;
      setState(() => _indexedChunks = count);
    } catch (_) {
      // Ignore storage lookup errors when running in headless test environments.
    }
  }

  Future<void> _handleSend(String query) async {
    final l10n = context.l10n;
    final userMsg = ChatMessage.user(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      message: query,
    );
    final placeholderId = '${userMsg.id}_ai';
    final loadingMsg = ChatMessage.ai(
      id: placeholderId,
      message: '',
      isGenerating: true,
    );

    setState(() {
      _messages.add(userMsg);
      _messages.add(loadingMsg);
      _isGenerating = true;
    });
    _scrollToBottom();

    try {
      await _refreshChunkCount();
      final replyText = await _aiService.generateResponse(
        userQuery: query,
        noContextMessage: l10n.chatNoContextResponse,
      );

      if (!mounted) return;
      setState(() {
        final idx = _messages.indexWhere((m) => m.id == placeholderId);
        if (idx != -1) {
          _messages[idx] = ChatMessage.ai(
            id: placeholderId,
            message: replyText,
          );
        }
        _isGenerating = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        final idx = _messages.indexWhere((m) => m.id == placeholderId);
        if (idx != -1) {
          _messages[idx] = ChatMessage.ai(
            id: placeholderId,
            message: l10n.chatErrorResponse,
            isError: true,
          );
        }
        _isGenerating = false;
      });
    }

    _scrollToBottom();
  }

  void _clearChat() {
    final l10n = context.l10n;
    setState(_messages.clear);
    ProteinBar.success(
      context,
      l10n.chatClearedToast,
      icon: LucideIcons.trash2,
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return ValueListenableBuilder<bool>(
      valueListenable: _prefs.isAiEnabledNotifier,
      builder: (context, isAiEnabled, _) {
        return ValueListenableBuilder<String>(
          valueListenable: _prefs.selectedModelIdNotifier,
          builder: (context, selectedModelId, _) {
            return ValueListenableBuilder<Set<String>>(
              valueListenable: _prefs.installedModelIdsNotifier,
              builder: (context, installedIds, _) {
                final isModelInstalled =
                    installedIds.contains(selectedModelId);

                return Scaffold(
                  appBar: CustomAppBar.chat(
                    actions: [
                      if (isAiEnabled &&
                          isModelInstalled &&
                          _messages.isNotEmpty)
                        IconButton(
                          onPressed: _clearChat,
                          icon: const Icon(LucideIcons.trash2, size: 19),
                          tooltip: l10n.chatClearTooltip,
                        ),
                    ],
                  ),
                  body: SafeArea(
                    top: false,
                    child: !isAiEnabled
                        ? _ChatStateView.optInRequired(
                            onAction: () => _prefs.setAiEnabled(true),
                          )
                        : !isModelInstalled
                            ? _ChatStateView.modelRequired(
                                modelName: _prefs.activeAiModel.displayName,
                                onAction: _openSettings,
                              )
                            : Column(
                                children: [
                                  Expanded(
                                    child: _messages.isEmpty
                                        ? _ChatStateView.ready(
                                            modelName:
                                                _prefs.activeAiModel.displayName,
                                            chunkCount: _indexedChunks,
                                          )
                                        : ListView.builder(
                                            controller: _scrollController,
                                            padding: const EdgeInsets.all(16),
                                            itemCount: _messages.length,
                                            itemBuilder: (context, index) {
                                              final msg = _messages[index];
                                              return msg.isUser
                                                  ? ChatBubble.user(
                                                      chatMessage: msg,
                                                    )
                                                  : ChatBubble.ai(
                                                      chatMessage: msg,
                                                    );
                                            },
                                          ),
                                  ),
                                  ChatInputBar(
                                    onSend: _handleSend,
                                    isBusy: _isGenerating,
                                  ),
                                ],
                              ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ChatStateView extends StatelessWidget {
  final IconData icon;
  final L10nText titleOf;
  final L10nText subtitleOf;
  final L10nText? actionLabelOf;
  final IconData? actionIcon;
  final Key? actionButtonKey;
  final VoidCallback? onAction;

  const _ChatStateView.optInRequired({
    required VoidCallback this.onAction,
  })  : icon = LucideIcons.shieldOff,
        titleOf = _optInTitle,
        subtitleOf = _optInSubtitle,
        actionLabelOf = _optInButtonLabel,
        actionIcon = LucideIcons.sparkles,
        actionButtonKey = const ValueKey('chat_opt_in_button');

  _ChatStateView.modelRequired({
    required String modelName,
    required VoidCallback this.onAction,
  })  : icon = LucideIcons.download,
        titleOf = _modelRequiredTitle,
        subtitleOf = ((l10n) => l10n.chatModelRequiredSubtitle(modelName)),
        actionLabelOf = _installModelButtonLabel,
        actionIcon = LucideIcons.download,
        actionButtonKey = const ValueKey('chat_install_model_button');

  _ChatStateView.ready({
    required String modelName,
    required int chunkCount,
  })  : icon = LucideIcons.botMessageSquare,
        titleOf = _readyTitle,
        subtitleOf = ((l10n) => l10n.chatEmptySubtitle(modelName, chunkCount)),
        actionLabelOf = null,
        actionIcon = null,
        actionButtonKey = null,
        onAction = null;

  static String _optInTitle(AppLocalizations l10n) =>
      l10n.chatOptInRequiredTitle;
  static String _optInSubtitle(AppLocalizations l10n) =>
      l10n.chatOptInRequiredSubtitle;
  static String _optInButtonLabel(AppLocalizations l10n) =>
      l10n.chatOptInButton;
  static String _modelRequiredTitle(AppLocalizations l10n) =>
      l10n.chatModelRequiredTitle;
  static String _installModelButtonLabel(AppLocalizations l10n) =>
      l10n.chatInstallModelButton;
  static String _readyTitle(AppLocalizations l10n) => l10n.chatEmptyTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final btnBg =
        isDark ? AppColors.secondaryDarkBlue : AppColors.primaryDarkBlue;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 44,
              color: isDark
                  ? AppColors.accentHighlight
                  : AppColors.primaryDarkBlue,
            ),
            const SizedBox(height: 16),
            Text(
              titleOf(l10n),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitleOf(l10n),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: secondaryColor,
              ),
              textAlign: TextAlign.center,
            ),
            if (onAction != null && actionLabelOf != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                key: actionButtonKey,
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: btnBg,
                  foregroundColor: AppColors.surfaceLight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
                icon: Icon(actionIcon ?? LucideIcons.sparkles, size: 17),
                label: Text(actionLabelOf!(l10n)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
