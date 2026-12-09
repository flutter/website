// Copyright 2026 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:collection/collection.dart';
import 'package:intl/intl.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:mime/mime.dart';

import '../../components/blog/client/blog_categories.dart';

extension type Post(Map<String, Object?> data) {
  static Post parse(
    Map<String, Object?> data, {
    required Iterable<BlogCategory> categories,
    String? source,
  }) {
    final post = tryParse(data);
    final sourceDescription = source == null ? '' : ' at "$source"';
    if (post == null) {
      throw ArgumentError(
        'Missing or invalid required blog post metadata$sourceDescription.',
      );
    }

    final supportedCategories = categories
        .map((category) => category.slug)
        .toSet();
    if (!supportedCategories.contains(post.category)) {
      throw ArgumentError(
        'Unsupported blog post category "${post.category}"'
        '$sourceDescription. Supported categories: '
        '${supportedCategories.join(', ')}.',
      );
    }

    validateCoverImage(data['coverImage'], source: source);
    return post;
  }

  /// Validates the cover image metadata, throwing if invalid.
  static void validateCoverImage(Object? coverImage, {String? source}) {
    final sourceDescription = source == null ? '' : ' at "$source"';
    switch (coverImage) {
      // Treat an empty map as absent.
      // The asset data loader adds an empty `coverImage` map to
      // pages without one when resolving the `page.coverImage.url` property.
      case null || Map(isEmpty: true):
        break;
      case final Map<String, Object?> coverData && {'url': final String url}
          when url.trim().isNotEmpty:
        final path = Uri.tryParse(url.trim())?.path ?? '';
        if (lookupMimeType(path)?.startsWith('video/') ?? false) {
          throw ArgumentError(
            'Invalid "coverImage" metadata$sourceDescription. '
            '"$url" is a video. Use an animated or static image instead.',
          );
        }

        final showInPost = switch (coverData['showInPost']) {
          null => true,
          final bool showInPost => showInPost,
          _ => throw ArgumentError(
            'Invalid "showInPost" in "coverImage" metadata$sourceDescription. '
            'Must be a boolean if provided.',
          ),
        };

        switch (coverData['alt']) {
          case String():
          case null when !showInPost:
            break;
          case null:
            throw ArgumentError(
              'Invalid "coverImage" metadata$sourceDescription. '
              'Must include an "alt" string when shown in the post '
              '(empty string for decorative).',
            );
          default:
            throw ArgumentError(
              'Invalid "alt" in "coverImage" metadata$sourceDescription. '
              'Must be a string if provided.',
            );
        }

        if (coverData['caption'] is! String?) {
          throw ArgumentError(
            'Invalid "caption" in "coverImage" metadata$sourceDescription. '
            'Must be a string if provided.',
          );
        }
      default:
        throw ArgumentError(
          'Invalid "coverImage" metadata$sourceDescription. '
          'Must include a non-empty "url" string.',
        );
    }
  }

  static Post? tryParse(Map<String, Object?> data) {
    if (data['title'] is! String ||
        data['description'] is! String ||
        data['publishDate'] is! String ||
        data['category'] is! String ||
        !_isValidAuthorProperty(data['author'])) {
      return null;
    }
    return Post(data);
  }

  String get title => data['title'] as String;
  String get description => data['description'] as String;

  /// The image URL used on blog cards, preferring `coverImage.url` and
  /// falling back to top-level `image` frontmatter if present.
  String? get cardImageUrl {
    final coverUrl = coverImage?.url;
    if (coverUrl != null && coverUrl.isNotEmpty) return coverUrl;
    final fallback = data['image'];
    return fallback is String && fallback.isNotEmpty ? fallback : null;
  }

  /// The post's cover image, or `null` if it doesn't have one.
  ///
  /// An empty map, as added by the asset data loader
  /// to posts without a cover image, is treated as absent.
  CoverImage? get coverImage => switch (data['coverImage']) {
    final Map<String, Object?> coverImageData when coverImageData.isNotEmpty =>
      CoverImage(coverImageData),
    _ => null,
  };
  String get publishDate => data['publishDate'] as String;

  DateTime get dateObject => DateTime.parse(publishDate);
  String get formattedDate => DateFormat.yMMMd().format(dateObject);

  List<String> get authorIds => switch (data['author']) {
    final String authorId => [authorId],
    final List<Object?> authorIds => authorIds.cast<String>(),
    _ => throw ArgumentError(
      'Post author is neither a string nor a list of strings for "$title".',
    ),
  };

  String get readingTime => data['readingTime'] as String? ?? '5 min read';
  String get category => data['category'] as String;
}

/// The cover image of a blog [Post],
/// as configured by the `coverImage` property in its front matter.
///
/// Besides optionally being shown at the top of the post,
/// the cover image is used as the post's image on blog cards and
/// as its social sharing image if no `socialImage` is specified.
extension type CoverImage(Map<String, Object?> data) {
  /// The image URL, already resolved by the page's asset data loader.
  String get url => data['url'] as String;

  /// The alternative text for the image, or `null` if not provided.
  ///
  /// An empty string marks the image as decorative.
  /// [Post.parse] requires this if [showInPost] is `true`.
  String? get alt => data['alt'] as String?;

  /// The optional caption, rendered as inline Markdown
  /// below the image when shown in the post.
  String? get caption => data['caption'] as String?;

  /// Whether the layout renders this image at the top of the post body.
  ///
  /// Defaults to `true` if not specified.
  bool get showInPost => data['showInPost'] != false;
}

extension type Author(Map<String, Object?> data) {
  String get name => data['name'] as String;
  String? get image => data['image'] as String?;
  String? get imageUrl => data['imageUrl'] as String?;
  String? get link => data['link'] as String?;

  String? resolveImageUrl(BuildContext context) {
    if (image case final localImage? when localImage.isNotEmpty) {
      return context.resolveAsset('/blog/author_images/$localImage');
    }
    if (imageUrl case final url? when url.isNotEmpty) {
      return url;
    }
    return null;
  }
}

extension BlogData on Page {
  Map<String, Object?> get blogData {
    if (data['blog'] case {'data': final Map<String, Object?> data}) {
      return data;
    } else {
      throw ArgumentError('Missing or invalid blog data.');
    }
  }

  List<BlogCategory> get blogCategories {
    final categories = blogData['categories'];
    if (categories is! List<Object?>) {
      throw ArgumentError('Missing or invalid blog categories');
    }
    return categories
        .map((c) => BlogCategory.fromMap(c as Map<String, Object?>))
        .toList();
  }

  String get blogAtomSubscribeTitle {
    if (blogData case {'atom': {'subscribeTitle': final String title}}) {
      return title;
    } else {
      throw Exception('Missing or invalid blog atom subscribe title.');
    }
  }

  Map<String, Object?> get blogAuthors {
    if (data['blog'] case {'authors': final Map<String, Object?> authors}) {
      return authors;
    } else {
      throw Exception('Missing or invalid blog authors.');
    }
  }

  /// Returns the author with the specified [id].
  Author authorById(String id) {
    final author = blogAuthors[id];
    if (author == null) {
      throw Exception('Author not found: $id');
    }
    if (author is! Map<String, Object?>) {
      throw Exception('Author data not found or invalid: $id');
    }
    return Author(author);
  }

  /// Returns the authors with the specified [ids].
  List<Author> authorsByIds(List<String> ids) => [
    for (final id in ids) authorById(id),
  ];
}

extension PostIndex on BuildContext {
  /// The blog's posts in publication order, newest first.
  List<({String url, Post post})> get blogPosts {
    final categories = page.blogCategories;
    final posts = <({String url, Post post})>[
      for (final page in pages)
        if (page.url.startsWith('/blog/'))
          (
            url: page.url,
            post: Post.parse(
              page.data.page,
              categories: categories,
              source: page.url,
            ),
          ),
    ];

    // ISO 8601 dates sort chronologically as strings,
    // which avoids parsing each date on every comparison.
    // Pages load in no fixed order, so the URL breaks ties
    // to keep same-day posts in a stable order across builds.
    return posts.sorted((a, b) {
      final byPublishDate = b.post.publishDate.compareTo(a.post.publishDate);
      return byPublishDate != 0 ? byPublishDate : a.url.compareTo(b.url);
    });
  }
}

/// Whether [author] is a valid author configuration:
/// either a single author ID or a non-empty list of author IDs.
bool _isValidAuthorProperty(Object? author) {
  return switch (author) {
    final String authorId => authorId.isNotEmpty,
    final List<Object?> authorIds =>
      authorIds.isNotEmpty &&
          authorIds.every(
            (authorId) => authorId is String && authorId.isNotEmpty,
          ),
    _ => false,
  };
}
