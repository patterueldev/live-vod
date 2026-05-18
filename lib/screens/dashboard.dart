import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../config/dashboard_constants.dart';
import '../models/vod_models.dart';
import '../providers/auth_provider.dart';
import '../providers/vod_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channels = ref.watch(channelsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('THE Free TV'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'video-chat') {
                context.push('/video-chat');
              } else if (value == 'logout') {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Confirm Logout'),
                    content: const Text('Are you sure you want to log out?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref.read(authNotifierProvider.notifier).logout();
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem<String>(
                value: 'video-chat',
                child: Text('Video Chat'),
              ),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Text('Logout'),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Ad Banner
            _AdBannerWidget(screenHeight: MediaQuery.of(context).size.height),

            // Channels List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: channels.length,
              itemBuilder: (context, index) {
                final channel = channels[index];
                return _ChannelCardWidget(channel: channel);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Ad Banner Widget
class _AdBannerWidget extends StatelessWidget {
  final double screenHeight;

  const _AdBannerWidget({required this.screenHeight});

  @override
  Widget build(BuildContext context) {
    final bannerHeight =
        screenHeight * DashboardConstants.bannerHeightRatio;

    return Container(
      height: bannerHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blueAccent.withValues(alpha: 0.8),
            Colors.purpleAccent.withValues(alpha: 0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          // Placeholder image
          Center(
            child: Image.network(
              'https://via.placeholder.com/800x300?text=Free+Live+TV+Banner',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey[800],
                );
              },
            ),
          ),
          // Overlay text
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Free Live TV',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        shadows: const [
                          Shadow(
                            blurRadius: 10,
                            color: Colors.black54,
                            offset: Offset(2, 2),
                          ),
                        ],
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'on your Phone!',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        shadows: const [
                          Shadow(
                            blurRadius: 8,
                            color: Colors.black54,
                            offset: Offset(2, 2),
                          ),
                        ],
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Channel Card Widget
class _ChannelCardWidget extends ConsumerWidget {
  final Channel channel;

  const _ChannelCardWidget({required this.channel});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: DashboardConstants.sectionVerticalPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Channel name
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DashboardConstants.channelHorizontalPadding,
            ),
            child: Text(
              channel.name,
              style: const TextStyle(
                fontSize: DashboardConstants.channelNameFontSize,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Horizontal scroll of content
          SizedBox(
            height: DashboardConstants.clipCardHeight,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: DashboardConstants.channelHorizontalPadding,
              ),
              itemCount: channel.clips.length + 1, // +1 for Live TV item
              itemBuilder: (context, index) {
                if (index == 0) {
                  // Live TV item (always first)
                  return _LiveItemCard(
                    channelName: channel.name,
                    liveUrl: channel.liveUrl,
                  );
                } else {
                  // Clip item
                  final clip = channel.clips[index - 1];
                  return _ClipItemCard(
                    clip: clip,
                    channelName: channel.name,
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Live TV Item Card
class _LiveItemCard extends StatelessWidget {
  final String channelName;
  final String liveUrl;

  const _LiveItemCard({
    required this.channelName,
    required this.liveUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashboardConstants.itemHorizontalPadding,
      ),
      child: GestureDetector(
        onTap: () {
          context.push(
            '/livetv?channel=${Uri.encodeComponent(channelName)}&url=${Uri.encodeComponent(liveUrl)}',
          );
        },
        child: AspectRatio(
          aspectRatio: DashboardConstants.clipAspectRatio,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(
                colors: [Colors.blue[800]!, Colors.blue[600]!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                // Placeholder image or live stream preview
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey[800],
                  ),
                  child: Image.network(
                    'https://via.placeholder.com/400x300?text=$channelName+LIVE',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.blue[900],
                        ),
                      );
                    },
                  ),
                ),
                // Live badge (bottom right)
                Positioned(
                  bottom: DashboardConstants.liveBadgePadding,
                  right: DashboardConstants.liveBadgePadding,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DashboardConstants.liveBadgePadding,
                      vertical: DashboardConstants.liveBadgePadding / 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: DashboardConstants.liveBadgeFontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Clip Item Card
class _ClipItemCard extends StatelessWidget {
  final Clip clip;
  final String channelName;

  const _ClipItemCard({
    required this.clip,
    required this.channelName,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashboardConstants.itemHorizontalPadding,
      ),
      child: GestureDetector(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Playing: ${clip.title}'),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        child: AspectRatio(
          aspectRatio: DashboardConstants.clipAspectRatio,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey[800],
            ),
            child: Stack(
              children: [
                // Thumbnail image
                Image.network(
                  clip.thumbnailUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[900],
                      child: Center(
                        child: Icon(
                          Icons.image_not_supported,
                          color: Colors.grey[600],
                        ),
                      ),
                    );
                  },
                ),
                // Gradient overlay for readability
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.black54,
                        ],
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
                // Title overlay
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          clip.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${(clip.durationSeconds / 60).ceil()} min',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
