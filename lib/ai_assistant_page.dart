import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import 'ai_service.dart';

class ChatMessage {
  const ChatMessage({required this.text, required this.isUser});

  final String text;
  final bool isUser;
}

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key, this.askQuestion});

  final Future<String> Function(String question)? askQuestion;

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  final TextEditingController _messageController = TextEditingController();

  final ScrollController _scrollController = ScrollController();

  late final Future<String> Function(String) _askQuestion =
      widget.askQuestion ?? AiService().askQuestion;

  bool _isLoading = false;

  final List<ChatMessage> _messages = [
    const ChatMessage(
      text:
          'Hello! I am your AI Hotel Assistant. '
          'I can help you find suitable hotels, compare '
          'prices and answer hotel-related questions. '
          'How can I help you today?',
      isUser: false,
    ),
  ];

  final List<String> _suggestedQuestions = [
    'Which hotel is the cheapest?',
    'Which hotel has the highest rating?',
    'Recommend a hotel below RM100.',
    'Which hotel is suitable for families?',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage([String? suggestedQuestion]) async {
    final question = (suggestedQuestion ?? _messageController.text).trim();

    if (question.isEmpty || _isLoading) {
      return;
    }

    if (question.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a shorter question.')),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _messages.add(ChatMessage(text: question, isUser: true));

      _isLoading = true;
    });

    _messageController.clear();
    _scrollToBottom();

    String answer;

    try {
      answer = await _askQuestion(question);
    } catch (_) {
      answer =
          'Sorry, something went wrong. '
          'Please try again.';
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _messages.add(ChatMessage(text: answer, isUser: false));

      _isLoading = false;
    });

    _scrollToBottom();
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.teal.shade600, Colors.teal.shade300],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Icon(Icons.auto_awesome, color: Colors.white, size: 36),

          SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Find your perfect stay',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                SizedBox(height: 6),

                Text(
                  'Powered by Gemini AI',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Display formatted Markdown for AI responses.
  Widget _buildAiResponse(String message) {
    final textColor = Theme.of(context).colorScheme.onSurface;

    return MarkdownBody(
      data: message,
      selectable: true,
      shrinkWrap: true,

      styleSheet: MarkdownStyleSheet(
        // Normal paragraphs
        p: TextStyle(color: textColor, fontSize: 14, height: 1.5),

        // Bold text
        strong: TextStyle(
          color: textColor,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),

        // Italic text
        em: TextStyle(
          color: textColor,
          fontSize: 14,
          fontStyle: FontStyle.italic,
        ),

        // Bullet points and numbered lists
        listBullet: TextStyle(color: textColor, fontSize: 14, height: 1.5),

        listIndent: 20,

        // Main headings
        h1: TextStyle(
          color: textColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),

        // Secondary headings
        h2: TextStyle(
          color: textColor,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),

        // Smaller headings
        h3: TextStyle(
          color: textColor,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),

        // Links
        a: TextStyle(
          color: Colors.teal.shade700,
          decoration: TextDecoration.underline,
        ),

        // Table headings
        tableHead: TextStyle(
          color: textColor,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),

        // Table contents
        tableBody: TextStyle(color: textColor, fontSize: 13),

        tableBorder: TableBorder.all(
          color: Theme.of(context).dividerColor,
          width: 1,
        ),

        tableCellsPadding: const EdgeInsets.all(8),

        // Spacing between Markdown blocks
        blockSpacing: 10,
      ),

      // Prevent automatic navigation to AI-generated links.
      onTapLink: (text, href, title) {},

      // Do not automatically load AI-generated external images.
      sizedImageBuilder: (config) {
        return Text(
          config.alt ?? 'Image unavailable',
          style: TextStyle(color: textColor, fontSize: 14),
        );
      },
    );
  }

  Widget _buildMessage(ChatMessage message) {
    final isUser = message.isUser;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,

      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),

      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          mainAxisAlignment: isUser
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // AI avatar
            if (!isUser) ...[
              CircleAvatar(
                backgroundColor: Colors.teal.shade100,
                child: Icon(
                  Icons.smart_toy_outlined,
                  color: Colors.teal.shade800,
                ),
              ),

              const SizedBox(width: 8),
            ],

            // Message bubble
            Flexible(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 500),

                padding: const EdgeInsets.all(14),

                decoration: BoxDecoration(
                  color: isUser
                      ? Colors.teal.shade700
                      : Theme.of(context).colorScheme.surfaceContainerHighest,

                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isUser ? 18 : 4),
                    bottomRight: Radius.circular(isUser ? 4 : 18),
                  ),
                ),

                // User messages use normal text.
                // AI messages use formatted Markdown.
                child: isUser
                    ? SelectableText(
                        message.text,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      )
                    : _buildAiResponse(message.text),
              ),
            ),

            // User avatar
            if (isUser) ...[
              const SizedBox(width: 8),

              CircleAvatar(
                backgroundColor: Colors.teal.shade700,
                child: const Icon(Icons.person, color: Colors.white),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestedQuestions() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Suggested questions',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final question in _suggestedQuestions)
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome, size: 16),

                  label: Text(question),

                  onPressed: _isLoading
                      ? null
                      : () {
                          _sendMessage(question);
                        },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.teal.shade100,
            child: Icon(Icons.smart_toy_outlined, color: Colors.teal.shade800),
          ),

          const SizedBox(width: 12),

          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),

          const SizedBox(width: 12),

          const Text('AI is thinking...'),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return SafeArea(
      top: false,

      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),

        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,

                    enabled: !_isLoading,

                    minLines: 1,
                    maxLines: 4,

                    textInputAction: TextInputAction.send,

                    onSubmitted: (_) {
                      _sendMessage();
                    },

                    decoration: InputDecoration(
                      hintText: 'Ask about hotels...',

                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                IconButton.filled(
                  tooltip: 'Send message',

                  style: IconButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                  ),

                  onPressed: _isLoading
                      ? null
                      : () {
                          _sendMessage();
                        },

                  icon: const Icon(Icons.send),
                ),
              ],
            ),

            const SizedBox(height: 8),

            const Text(
              'AI responses may be inaccurate. '
              'Verify hotel details before booking. '
              'Do not enter personal information.',

              textAlign: TextAlign.center,

              style: TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Hotel Assistant'),

        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.auto_awesome),
          ),
        ],
      ),

      body: Column(
        children: [
          _buildHeader(),

          Expanded(
            child: ListView(
              controller: _scrollController,

              padding: const EdgeInsets.symmetric(horizontal: 16),

              children: [
                for (final message in _messages) _buildMessage(message),

                if (_messages.length == 1) _buildSuggestedQuestions(),

                if (_isLoading) _buildLoadingIndicator(),
              ],
            ),
          ),

          _buildMessageInput(),
        ],
      ),
    );
  }
}
