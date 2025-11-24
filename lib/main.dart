import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const ThaiNewsApp());
}

// ---------------------------------------------------------------------------
// Main Application Widget
// ---------------------------------------------------------------------------
class ThaiNewsApp extends StatelessWidget {
  const ThaiNewsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thailand News Wiki',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00247D),
          secondary: const Color(0xFFDA291C),
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Color(0xFFF8F9FA),
          titleTextStyle: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
          iconTheme: IconThemeData(color: Colors.black87),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

// ---------------------------------------------------------------------------
// Data Model
// ---------------------------------------------------------------------------
class NewsItem {
  final String title;
  final String summary;
  final String fullContent;
  final String imageUrl;
  final String date;
  final String category;
  final String sourceUrl;
  final String publisher;
  final bool isOffline; // New flag to distinguish live vs archive

  const NewsItem({
    required this.title,
    required this.summary,
    required this.fullContent,
    required this.imageUrl,
    required this.date,
    required this.category,
    this.sourceUrl = '',
    this.publisher = 'News Source',
    this.isOffline = false,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json, String category) {
    String cleanSummary =
        json['description']?.replaceAll(RegExp(r'<[^>]*>'), '') ??
        'No summary available.';

    String rawTitle = json['title'] ?? 'No Title';
    String title = rawTitle;
    String publisher = 'Google News';

    if (rawTitle.contains(' - ')) {
      final parts = rawTitle.split(' - ');
      publisher = parts.last;
      title = parts.sublist(0, parts.length - 1).join(' - ');
    }

    return NewsItem(
      title: title,
      summary: cleanSummary,
      fullContent: json['content'] ?? cleanSummary,
      imageUrl: json['enclosure']?['link'] ?? _getRandomImage(category),
      date: _formatDate(json['pubDate']),
      category: category,
      sourceUrl: json['link'] ?? '',
      publisher: publisher,
      isOffline: false, // Live data
    );
  }

  static String _getRandomImage(String category) {
    final random = Random().nextInt(100);
    final keyword = category.toLowerCase();
    return "https://picsum.photos/seed/$keyword$random/600/400";
  }

  static String _formatDate(String? rawDate) {
    if (rawDate == null) return 'Recent';
    try {
      return rawDate.substring(0, 16);
    } catch (e) {
      return 'Recent';
    }
  }
}

// ---------------------------------------------------------------------------
// Service: News Fetcher
// ---------------------------------------------------------------------------
class NewsService {
  static const String _baseUrl =
      "https://api.rss2json.com/v1/api.json?rss_url=";

  Future<List<NewsItem>> fetchNews(String category) async {
    // 1. Construct URL
    String query = "Thailand $category";
    // Adding a timestamp to cache-bust to ensure we get fresh data
    String rssUrl =
        "https://news.google.com/rss/search?q=${Uri.encodeComponent(query)}&hl=en-TH&gl=TH&ceid=TH:en";
    String finalUrl = "$_baseUrl$rssUrl";

    try {
      debugPrint("Attempting to fetch: $finalUrl");

      // 2. Fetch with User-Agent to avoid blocks
      final response = await http.get(
        Uri.parse(finalUrl),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
        },
      );

      debugPrint("Response Status: ${response.statusCode}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['status'] == 'ok') {
          final List<dynamic> items = data['items'];
          debugPrint("Success! Found ${items.length} items.");
          return items
              .map((json) => NewsItem.fromJson(json, category))
              .toList();
        } else {
          debugPrint("API Error: ${data['message']}");
          throw Exception("API Error: ${data['message']}");
        }
      } else {
        throw Exception("HTTP Error: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("FETCH FAILED: $e");
      // Return fallback data if internet fails
      return _getFallbackData(category);
    }
  }

  // -------------------------------------------------------------------------
  // Fallback Data (Offline Support)
  // -------------------------------------------------------------------------
  List<NewsItem> _getFallbackData(String category) {
    final allFallbackNews = [
      NewsItem(
        category: 'Politics',
        title: "New Government's Economic Reform",
        summary:
            "PM Paetongtarn Shinawatra vows to tackle economic woes and expand opportunities.",
        date: "Nov 23, 2025",
        imageUrl: "https://picsum.photos/seed/politics1/600/400",
        fullContent:
            "The new government, led by Prime Minister Paetongtarn Shinawatra...",
        publisher: "Wiki Archive",
        isOffline: true,
      ),
      NewsItem(
        category: 'Politics',
        title: "Marriage Equality Bill Finalized",
        summary:
            "Thailand becomes the first nation in Southeast Asia to recognize same-sex relationships.",
        date: "Sep 2025",
        imageUrl: "https://picsum.photos/seed/politics2/600/400",
        fullContent:
            "In a historic milestone for human rights in the region...",
        publisher: "Wiki Archive",
        isOffline: true,
      ),
      NewsItem(
        category: 'Tourism',
        title: "35 Million Visitors Milestone",
        summary: "Thailand celebrates a massive recovery in tourism numbers.",
        date: "Dec 2024",
        imageUrl: "https://picsum.photos/seed/tourism1/600/400",
        fullContent: "The Tourism Authority of Thailand (TAT) has announced...",
        publisher: "Wiki Archive",
        isOffline: true,
      ),
      NewsItem(
        category: 'Tourism',
        title: "Amazing Thailand 2025",
        summary:
            "Grand Tourism Year focuses on high-value, sustainable travel.",
        date: "Jan 2025",
        imageUrl: "https://picsum.photos/seed/tourism2/600/400",
        fullContent:
            "The 'Amazing Thailand Grand Tourism and Sports Year 2025' campaign...",
        publisher: "Wiki Archive",
        isOffline: true,
      ),
      NewsItem(
        category: 'Technology',
        title: "Government's 'Cloud First' Policy",
        summary:
            "Partnerships with Microsoft and Google to build massive data center infrastructure.",
        date: "Oct 2025",
        imageUrl: "https://picsum.photos/seed/tech1/600/400",
        fullContent:
            "The Ministry of Digital Economy and Society (MDES) is aggressively pursuing...",
        publisher: "Wiki Archive",
        isOffline: true,
      ),
      NewsItem(
        category: 'Technology',
        title: "AI & 5.5G Rollout",
        summary:
            "Thailand advances towards 5.5G to support autonomous factories.",
        date: "Nov 2025",
        imageUrl: "https://picsum.photos/seed/tech2/600/400",
        fullContent: "Thailand is accelerating its network infrastructure...",
        publisher: "Wiki Archive",
        isOffline: true,
      ),
    ];
    return allFallbackNews.where((i) => i.category == category).toList();
  }
}

// ---------------------------------------------------------------------------
// Screen: Home Screen with Tabs
// ---------------------------------------------------------------------------
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.newspaper, color: Color(0xFFDA291C)),
              SizedBox(width: 8),
              Text("ThaiNews Live"),
            ],
          ),
          bottom: const TabBar(
            labelColor: Color(0xFF00247D),
            unselectedLabelColor: Colors.grey,
            indicatorColor: Color(0xFFDA291C),
            tabs: [
              Tab(icon: Icon(Icons.gavel), text: "Politics"),
              Tab(icon: Icon(Icons.travel_explore), text: "Tourism"),
              Tab(icon: Icon(Icons.memory), text: "Tech"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            NewsListPage(category: 'Politics'),
            NewsListPage(category: 'Tourism'),
            NewsListPage(category: 'Technology'),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widget: Live News List (Async)
// ---------------------------------------------------------------------------
class NewsListPage extends StatefulWidget {
  final String category;
  const NewsListPage({super.key, required this.category});

  @override
  State<NewsListPage> createState() => _NewsListPageState();
}

class _NewsListPageState extends State<NewsListPage>
    with AutomaticKeepAliveClientMixin {
  final NewsService _newsService = NewsService();
  late Future<List<NewsItem>> _newsFuture;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _newsFuture = _newsService.fetchNews(widget.category);
  }

  Future<void> _refreshNews() async {
    setState(() {
      _newsFuture = _newsService.fetchNews(widget.category);
    });
    // Wait for the future to complete so we can check if it failed
    final items = await _newsFuture;
    if (items.isNotEmpty && items.first.isOffline) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Connection failed. Showing archived data."),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return RefreshIndicator(
      onRefresh: _refreshNews,
      color: const Color(0xFFDA291C),
      child: FutureBuilder<List<NewsItem>>(
        future: _newsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Determine if we are showing offline data
          final bool isOffline =
              snapshot.hasData &&
              snapshot.data!.isNotEmpty &&
              snapshot.data!.first.isOffline;

          final newsList = snapshot.data ?? [];

          return Column(
            children: [
              // Offline Banner
              if (isOffline)
                Container(
                  width: double.infinity,
                  color: Colors.orange[800],
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: const Text(
                    "Offline Mode: Showing Archived Data",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),

              // News List
              Expanded(
                child: newsList.isEmpty
                    ? const Center(child: Text("No news found."))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: newsList.length,
                        itemBuilder: (context, index) {
                          return NewsCard(newsItem: newsList[index]);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widget: News Card
// ---------------------------------------------------------------------------
class NewsCard extends StatelessWidget {
  final NewsItem newsItem;

  const NewsCard({super.key, required this.newsItem});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => NewsDetailScreen(newsItem: newsItem),
            ),
          );
        },
        child: Card(
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Section
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  newsItem.imageUrl,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      color: Colors.grey[200],
                      child: const Center(child: CircularProgressIndicator()),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[300],
                      child: const Center(
                        child: Icon(
                          Icons.newspaper,
                          color: Colors.grey,
                          size: 40,
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Content
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Row: Category + Live/Archive Badge
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            newsItem.category.toUpperCase(),
                            style: TextStyle(
                              color: Colors.blue[800],
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Live vs Archive Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: newsItem.isOffline
                                ? Colors.grey[300]
                                : Colors.green[100],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                newsItem.isOffline ? Icons.archive : Icons.wifi,
                                size: 10,
                                color: newsItem.isOffline
                                    ? Colors.grey[700]
                                    : Colors.green[800],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                newsItem.isOffline ? "ARCHIVE" : "LIVE",
                                style: TextStyle(
                                  color: newsItem.isOffline
                                      ? Colors.grey[800]
                                      : Colors.green[900],
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Publisher & Date
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            newsItem.publisher.toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFFDA291C),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          newsItem.date,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      newsItem.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      newsItem.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen: News Detail
// ---------------------------------------------------------------------------
class NewsDetailScreen extends StatelessWidget {
  final NewsItem newsItem;

  const NewsDetailScreen({super.key, required this.newsItem});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250.0,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF00247D),
            flexibleSpace: FlexibleSpaceBar(
              background: Image.network(
                newsItem.imageUrl,
                fit: BoxFit.cover,
                color: Colors.black.withOpacity(0.3),
                colorBlendMode: BlendMode.darken,
                errorBuilder: (context, error, stackTrace) =>
                    Container(color: Colors.grey),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.source,
                        size: 16,
                        color: const Color(0xFFDA291C),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        newsItem.publisher,
                        style: const TextStyle(
                          color: Color(0xFFDA291C),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.access_time,
                        size: 14,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        newsItem.date,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    newsItem.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 24),
                  Text(
                    newsItem.fullContent,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.8,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 30),
                  if (newsItem.sourceUrl.isNotEmpty)
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          // Note: In a real environment, use url_launcher
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Open browser to: ${newsItem.sourceUrl}",
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.open_in_browser),
                        label: const Text("Read Full Article"),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: const Color(0xFF00247D),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
