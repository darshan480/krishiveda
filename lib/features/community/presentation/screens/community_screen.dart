import 'package:flutter/material.dart';

import '../../../../data/models/base_entity.dart';
import '../../data/community_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';
import '../../../profile/presentation/profile_controller.dart';

/// Local-first Farmer Community Q&A and peer knowledge exchange screen.
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({
    super.key,
    required this.communityRepository,
    required this.dashboardController,
    required this.profileController,
    this.embedded = false,
  });

  final SqliteCommunityRepository communityRepository;
  final DashboardController dashboardController;
  final ProfileController profileController;
  final bool embedded;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  static const List<String> _categories = <String>[
    'all',
    'general',
    'crops',
    'pest_disease',
    'water_soil',
    'waste_to_wealth',
  ];

  List<CommunityPost> _posts = <CommunityPost>[];
  String _selectedCategory = 'all';
  bool _loading = true;

  String get _ownerId =>
      widget.dashboardController.authController.state.session?.user.id ??
      widget.dashboardController.authController.state.localUser?.id ??
      '';
  String get _authorName =>
      widget.profileController.state.user?.fullName ?? 'KRISHIVEDA Farmer';

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    if (_ownerId.isEmpty) {
      setState(() {
        _loading = false;
        _posts = <CommunityPost>[];
      });
      return;
    }
    setState(() => _loading = true);
    final List<CommunityPost> loaded = await widget.communityRepository.listPosts(
      ownerId: _ownerId,
      category: _selectedCategory,
    );
    if (!mounted) return;
    setState(() {
      _posts = loaded;
      _loading = false;
    });
  }

  Future<void> _showCreatePostDialog() async {
    final TextEditingController titleController = TextEditingController();
    final TextEditingController bodyController = TextEditingController();
    String category = 'general';

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              title: const Text('Ask or Share with Community'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Topic'),
                      items: _categories
                          .where((String c) => c != 'all')
                          .map(
                            (String c) => DropdownMenuItem<String>(
                              value: c,
                              child: Text(c.replaceAll('_', ' ')),
                            ),
                          )
                          .toList(),
                      onChanged: (String? v) {
                        if (v != null) setDialogState(() => category = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: bodyController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Question or Farming Tip',
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Save Post'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true &&
        _ownerId.isNotEmpty &&
        titleController.text.trim().isNotEmpty &&
        bodyController.text.trim().isNotEmpty) {
      await widget.communityRepository.createPost(
        CommunityPost(
          ownerId: _ownerId,
          authorName: _authorName,
          category: category,
          title: titleController.text.trim(),
          body: bodyController.text.trim(),
        ),
      );
      await _loadPosts();
    }
  }

  Future<void> _openPostDetails(CommunityPost post) async {
    final TextEditingController commentController = TextEditingController();
    List<CommunityComment> comments =
        await widget.communityRepository.listCommentsForPost(
      post.id,
      ownerId: _ownerId,
    );
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    post.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(post.body),
                  const Divider(height: 20),
                  Text(
                    'Comments (${comments.length})',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  if (comments.isEmpty)
                    const Text('No comments yet.')
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 180),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: comments.length,
                        itemBuilder: (BuildContext context, int i) {
                          final CommunityComment c = comments[i];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(c.authorName),
                            subtitle: Text(c.body),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: commentController,
                          decoration: const InputDecoration(
                            hintText: 'Add a comment...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          final String text = commentController.text.trim();
                          if (text.isEmpty) return;
                          await widget.communityRepository.addComment(
                            CommunityComment(
                              ownerId: _ownerId,
                              postId: post.id,
                              authorName: _authorName,
                              body: text,
                            ),
                          );
                          commentController.clear();
                          final List<CommunityComment> refreshed = await widget
                              .communityRepository
                              .listCommentsForPost(post.id, ownerId: _ownerId);
                          setSheetState(() => comments = refreshed);
                        },
                        child: const Text('Reply'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Widget content = Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Ask questions, share tips & verify cloud sync status.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _showCreatePostDialog,
                icon: const Icon(Icons.add_comment_outlined, size: 18),
                label: const Text('Ask / Post'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            itemCount: _categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (BuildContext context, int i) {
              final String cat = _categories[i];
              return ChoiceChip(
                label: Text(cat.replaceAll('_', ' ')),
                selected: _selectedCategory == cat,
                onSelected: (_) {
                  setState(() => _selectedCategory = cat);
                  _loadPosts();
                },
              );
            },
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _posts.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No community posts yet. Create a post offline or online—it will sync to Supabase once connected.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
                      itemCount: _posts.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext context, int index) {
                        final CommunityPost post = _posts[index];
                        final bool isPendingSync =
                            post.syncStatus != SyncStatus.synced;
                        return Card(
                          child: ListTile(
                            onTap: () => _openPostDetails(post),
                            title: Text(
                              post.title,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const SizedBox(height: 4),
                                Text(
                                  post.body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  children: <Widget>[
                                    Chip(
                                      label: Text(
                                        isPendingSync
                                            ? 'Local Draft (Pending Cloud Sync)'
                                            : 'Synced',
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    if (post.isReported)
                                      const Chip(
                                        label: Text('Reported'),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: IconButton(
                              tooltip: 'Report post',
                              onPressed: post.isReported
                                  ? null
                                  : () async {
                                      await widget.communityRepository.reportPost(
                                        post.id,
                                        ownerId: _ownerId,
                                      );
                                      await _loadPosts();
                                    },
                              icon: const Icon(Icons.flag_outlined),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Farmer Community')),
      body: content,
    );
  }
}
