import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// 두 화면이 일정을 공유할 수 있도록 전역 변수로 분리
final Map<String, List<Map<String, String>>> globalEvents = {};

// 다크 모드 상태를 앱 전체에서 공유하기 위한 전역 알리미
final ValueNotifier<bool> isDarkModeNotifier = ValueNotifier(false);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  
  isDarkModeNotifier.value = prefs.getBool('isDarkMode') ?? false;
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkModeNotifier,
      builder: (context, isDark, child) {
        return MaterialApp(
          title: 'Analogue Days',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            scaffoldBackgroundColor: Colors.white,
            brightness: Brightness.light,
            fontFamily: 'CustomFont',
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.black,
              primary: Colors.black,
              secondary: Colors.grey,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            scaffoldBackgroundColor: const Color(0xFF121212),
            brightness: Brightness.dark,
            fontFamily: 'CustomFont',
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.white,
              primary: Colors.white,
              secondary: Colors.grey,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          home: const MainScreen(),
        );
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  static const List<Widget> _widgetOptions = <Widget>[
    ScheduleScreen(),
    DetoxScreen(),
    SettingsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Analogue Days',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w300,
            fontSize: 20,
            fontFamily: 'CustomFont',
          ),
        ),
        backgroundColor: bgColor,
        foregroundColor: textColor,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(color: borderColor, width: 0.5),
        ),
      ),
      body: _widgetOptions.elementAt(_selectedIndex),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: borderColor, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month), label: '일정'),
            BottomNavigationBarItem(icon: Icon(Icons.spa), label: '디톡스'),
            BottomNavigationBarItem(icon: Icon(Icons.settings), label: '설정'),
          ],
          currentIndex: _selectedIndex,
          selectedItemColor: textColor,
          unselectedItemColor: Colors.grey,
          backgroundColor: bgColor,
          elevation: 0,
          onTap: _onItemTapped,
        ),
      ),
    );
  }
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  
  DateTime _startTime = DateTime.now();
  DateTime _endTime = DateTime.now().add(const Duration(hours: 1));
  
  String _selectedDetoxType = '오늘의 질문';
  final List<String> _detoxTypes = const ['오늘의 질문', '책 속의 문단', '최근 이슈'];

  final TextEditingController _activityController = TextEditingController();

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String get _startTimeText => _formatTime(_startTime);
  String get _endTimeText => _formatTime(_endTime);

  String _getDateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String get _selectedDateKey => _getDateKey(_selectedDay);

  List<Map<String, String>> _eventsForDay(DateTime date) {
    return globalEvents[_getDateKey(date)] ?? [];
  }

  List<Map<String, String>> get _selectedEvents => _eventsForDay(_selectedDay);

  int _compareTimes(String a, String b) {
    final aStart = a.split('~')[0].trim();
    final bStart = b.split('~')[0].trim();
    return aStart.compareTo(bStart);
  }

  @override
  void dispose() {
    _activityController.dispose();
    super.dispose();
  }

  void _showTimePicker(BuildContext context, bool isStart) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    showCupertinoModalPopup(
      context: context,
      builder: (_) => Container(
        color: cardColor,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 50,
                decoration: BoxDecoration(
                  color: cardColor,
                  border: Border(
                    bottom: BorderSide(color: borderColor, width: 0.5),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.centerRight,
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    '완료',
                    style: TextStyle(
                      color: textColor,
                      fontFamily: 'CustomFont',
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 260,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: true,
                  backgroundColor: cardColor,
                  initialDateTime: isStart ? _startTime : _endTime,
                  onDateTimeChanged: (DateTime newTime) {
                    setState(() {
                      if (isStart) {
                        _startTime = newTime;
                      } else {
                        _endTime = newTime;
                      }
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final onPrimaryColor = isDark ? Colors.black : Colors.white;

    return SingleChildScrollView(
      child: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            eventLoader: (day) => _eventsForDay(day),
            calendarStyle: CalendarStyle(
              markerDecoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
              markerSize: 6,
              todayDecoration: const BoxDecoration(color: Colors.grey, shape: BoxShape.circle),
              selectedDecoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
              todayTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w300),
              selectedTextStyle: TextStyle(color: onPrimaryColor, fontWeight: FontWeight.w300),
              defaultTextStyle: TextStyle(color: textColor, fontWeight: FontWeight.w300),
              weekendTextStyle: TextStyle(color: textColor, fontWeight: FontWeight.w300),
              outsideTextStyle: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w300),
            ),
            headerStyle: HeaderStyle(
              titleTextStyle: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w300,
                fontSize: 16,
                fontFamily: 'CustomFont',
              ),
              formatButtonVisible: false,
              titleCentered: true,
              leftChevronIcon: Icon(Icons.chevron_left, color: textColor),
              rightChevronIcon: Icon(Icons.chevron_right, color: textColor),
            ),
            daysOfWeekStyle: const DaysOfWeekStyle(
              weekdayStyle: TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w300,
                fontFamily: 'CustomFont',
              ),
              weekendStyle: TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w300,
                fontFamily: 'CustomFont',
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: _selectedEvents.isEmpty
                ? Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    child: Text(
                      '등록된 일정이 없습니다.',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w300,
                        fontFamily: 'CustomFont',
                        fontSize: 15,
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _selectedEvents.length,
                    itemBuilder: (context, index) {
                      final item = _selectedEvents[index];
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: borderColor, width: 1),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          title: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                item['time'] ?? '',
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'CustomFont',
                                  fontSize: 16,
                                ),
                              ),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '[${item['detoxType'] ?? '오늘의 질문'}]',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                                        fontWeight: FontWeight.w300,
                                        fontFamily: 'CustomFont',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      Icons.delete_outline, 
                                      size: 18, 
                                      color: isDark ? Colors.grey.shade600 : Colors.grey.shade400
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        globalEvents[_selectedDateKey]!.removeAt(index);
                                        if (globalEvents[_selectedDateKey]!.isEmpty) {
                                          globalEvents.remove(_selectedDateKey);
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              item['activity'] ?? '',
                              style: TextStyle(
                                fontWeight: FontWeight.w300,
                                color: textColor,
                                fontFamily: 'CustomFont',
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              children: [
                // ✨ 중앙 정렬 및 너비 고정 적용 완료!
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 130, // 고정 너비 지정
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: borderColor, width: 1),
                      ),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => _showTimePicker(context, true),
                        child: Text(
                          _startTimeText,
                          style: TextStyle(
                            color: textColor,
                            fontFamily: 'CustomFont',
                            fontWeight: FontWeight.w300,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0), // 여백 조정
                      child: Text(
                        '~',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w300,
                          fontFamily: 'CustomFont',
                        ),
                      ),
                    ),
                    Container(
                      width: 130, // 고정 너비 지정
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: borderColor, width: 1),
                      ),
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => _showTimePicker(context, false),
                        child: Text(
                          _endTimeText,
                          style: TextStyle(
                            color: textColor,
                            fontFamily: 'CustomFont',
                            fontWeight: FontWeight.w300,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: TextField(
                    controller: _activityController,
                    style: TextStyle(
                      color: textColor,
                      fontFamily: 'CustomFont',
                      fontWeight: FontWeight.w300,
                    ),
                    decoration: InputDecoration(
                      hintText: '할 일 입력',
                      hintStyle: TextStyle(
                        color: Colors.grey.shade500,
                        fontFamily: 'CustomFont',
                        fontWeight: FontWeight.w300,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: borderColor, width: 1),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: borderColor, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: borderColor, width: 1),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '디톡스 종류 선택',
                    style: TextStyle(
                      fontSize: 14,
                      color: textColor,
                      fontWeight: FontWeight.w300,
                      fontFamily: 'CustomFont',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _detoxTypes.map((type) {
                    final isSelected = _selectedDetoxType == type;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDetoxType = type;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? primaryColor : cardColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isSelected ? primaryColor : borderColor, width: 1),
                        ),
                        child: Text(
                          type,
                          style: TextStyle(
                            color: isSelected ? onPrimaryColor : Colors.grey.shade500,
                            fontSize: 13,
                            fontWeight: FontWeight.w300,
                            fontFamily: 'CustomFont',
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cardColor,
                      foregroundColor: textColor,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: borderColor, width: 1),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () {
                      final timeText = '$_startTimeText ~ $_endTimeText';
                      final activityText = _activityController.text.trim();
                      if (activityText.isEmpty) {
                        return;
                      }
                      setState(() {
                        globalEvents.putIfAbsent(_selectedDateKey, () => []);
                        globalEvents[_selectedDateKey]!.add(
                          {
                            'time': timeText,
                            'activity': activityText,
                            'detoxType': _selectedDetoxType,
                          },
                        );
                        globalEvents[_selectedDateKey]!.sort((a, b) => _compareTimes(a['time'] ?? '', b['time'] ?? ''));
                        _activityController.clear();
                        _selectedDetoxType = '오늘의 질문';
                      });
                    },
                    child: Text(
                      '일정 저장',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontFamily: 'CustomFont',
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class DetoxScreen extends StatefulWidget {
  const DetoxScreen({super.key});

  @override
  State<DetoxScreen> createState() => _DetoxScreenState();
}

class _DetoxScreenState extends State<DetoxScreen> {
  // 실제 API 키 입력 완료!
  static const String _apiKey = 'AIzaSyD88NhIzhW82-h9XoceXPj8AghaUhkPJHo';

  final TextEditingController _journalController = TextEditingController();
  final List<String> _records = [];
  final List<String> _tabLabels = const ['오늘의 질문', '책 속의 문단', '최근 이슈'];
  int _selectedTab = 0;
  SharedPreferences? _prefs;

  bool _isLoadingAi = false;
  String _errorMessage = ''; 
  
  String _aiQuestion = '';
  List<Map<String, String>> _aiBooks = [];
  List<Map<String, String>> _aiIssues = [];

  bool _isQuestionFetched = false;
  bool _isBooksFetched = false;
  bool _isIssuesFetched = false;

  @override
  void initState() {
    super.initState();
    _loadRecords();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndFetchAiContent(_selectedTab);
    });
  }

  Future<void> _loadRecords() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    final storedRecords = prefs.getStringList('detox_journal') ?? [];
    setState(() {
      _records.clear();
      _records.addAll(storedRecords);
    });
  }

  Future<void> _saveRecords() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setStringList('detox_journal', _records);
  }

  @override
  void dispose() {
    _journalController.dispose();
    super.dispose();
  }

  Future<void> _checkAndFetchAiContent(int tabIndex) async {
    final currentTabLabel = _tabLabels[tabIndex];
    
    if (!_isUnlocked(currentTabLabel)) return; 
    
    if (_apiKey.isEmpty || _apiKey == '여기에_발급받은_키를_넣으세요') {
      setState(() {
        _errorMessage = '상단 코드의 _apiKey 변수에 실제 구글 API 키를 입력해 주세요.';
      });
      return; 
    } 

    // --- 🕒 1. 설정된 일정의 시간 길이를 분(minute) 단위로 계산 ---
    int durationMinutes = 30; // 기본값
    final now = DateTime.now();
    final dateKey = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final todayEvents = globalEvents[dateKey] ?? [];

    for (var event in todayEvents) {
      if (event['detoxType'] == currentTabLabel) {
        final timeRange = event['time'] ?? '';
        final parts = timeRange.split('~');
        if (parts.length == 2) {
          try {
            final startParts = parts[0].trim().split(':');
            final endParts = parts[1].trim().split(':');
            final startTime = DateTime(now.year, now.month, now.day, int.parse(startParts[0]), int.parse(startParts[1]));
            final endTime = DateTime(now.year, now.month, now.day, int.parse(endParts[0]), int.parse(endParts[1]));
            durationMinutes = endTime.difference(startTime).inMinutes;
            if (durationMinutes <= 0) durationMinutes = 30; // 방어 로직
          } catch (e) {
            // 시간 파싱 에러 시 기본값 사용
          }
        }
      }
    }

    // 이미 데이터를 가져왔다면 다시 가져오지 않음
    if (tabIndex == 0 && _isQuestionFetched) return;
    if (tabIndex == 1 && _isBooksFetched) return;
    if (tabIndex == 2 && _isIssuesFetched) return;

    setState(() { 
      _isLoadingAi = true; 
      _errorMessage = ''; 
    });

    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      
      // --- 🧠 2. 탭과 일정 길이에 따라 변화하는 동적 프롬프트 설정 ---
      if (tabIndex == 0) {
        // 오늘의 질문은 기존대로 깊이 있는 한 문장을 요구
        final prompt = "당신은 사색을 돕는 냉철하고 담백한 철학가입니다. 불특정 다수의 현대인 사용자가 스스로의 내면을 돌아볼 수 있는 깊이 있는 철학적 질문 1가지를 간결하고 다정한 무채색 어조로 작성해 주세요. 다른 인사말이나 부가 설명은 절대 하지 말고, 오직 질문 한 문장만 딱 출력해 주세요.";
        final response = await model.generateContent([Content.text(prompt)]);
        if (response.text != null && response.text!.isNotEmpty) {
          setState(() {
            _aiQuestion = response.text!.trim();
            _isQuestionFetched = true;
          });
        } else {
          throw Exception("AI가 빈 답변을 반환했습니다.");
        }
      } else if (tabIndex == 1) {
        // 책 속 문단: durationMinutes 를 전달하여 깊이/분량을 조절
        final prompt = "당신은 사색을 돕는 냉철하고 담백한 철학가입니다. 사용자가 온전히 집중할 수 있는 시간이 딱 $durationMinutes분 주어졌습니다. 이 시간 분량에 맞춰 깊게 사색하며 읽을 수 있는 문학이나 철학 책 속의 문단 딱 1개만 추천해 주세요. 시간이 길다면 문단의 길이와 해석을 깊고 길게, 짧다면 핵심만 강렬하게 작성해 주세요. 앞뒤 설명 없이 오직 아래 JSON 배열 형식으로만 반환하세요: [{\"title\": \"책제목\", \"author\": \"저자\", \"quote\": \"시간 길이에 맞춘 깊이 있는 추천 문단과 당신만의 통찰력 있는 해석\"}]";
        final response = await model.generateContent([Content.text(prompt)]);
        if (response.text != null) {
          String rawJson = response.text!.trim();
          int start = rawJson.indexOf('[');
          int end = rawJson.lastIndexOf(']');
          if (start != -1 && end != -1 && end > start) {
            rawJson = rawJson.substring(start, end + 1);
            final parsed = jsonDecode(rawJson);
            setState(() {
              _aiBooks = List<Map<String, String>>.from(parsed.map((x) => Map<String, String>.from(x)));
              _isBooksFetched = true;
            });
          } else {
            throw Exception("올바른 데이터 형식을 찾지 못했습니다.");
          }
        }
      } else if (tabIndex == 2) {
        // 최근 이슈: durationMinutes 를 전달하여 깊이/분량을 조절
        final prompt = "당신은 사색을 돕는 통찰력 있는 분석가입니다. 사용자가 온전히 집중할 수 있는 시간이 딱 $durationMinutes분 주어졌습니다. 이 시간 분량에 맞춰 비판적으로 고찰해볼 만한 최근 사회, 기술, 문화 트렌드 이슈 딱 1개만 추천해 주세요. 시간이 길다면 이슈의 배경과 논점을 깊고 길게, 짧다면 핵심만 강렬하게 작성해 주세요. 앞뒤 설명 없이 오직 아래 JSON 배열 형식으로만 반환하세요: [{\"title\": \"이슈 제목\", \"summary\": \"시간 길이에 맞춘 깊이 있는 이슈 요약 및 비판적 분석\", \"date\": \"YYYY-MM-DD\"}]";
        final response = await model.generateContent([Content.text(prompt)]);
        if (response.text != null) {
          String rawJson = response.text!.trim();
          int start = rawJson.indexOf('[');
          int end = rawJson.lastIndexOf(']');
          if (start != -1 && end != -1 && end > start) {
            rawJson = rawJson.substring(start, end + 1);
            final parsed = jsonDecode(rawJson);
            setState(() {
              _aiIssues = List<Map<String, String>>.from(parsed.map((x) => Map<String, String>.from(x)));
              _isIssuesFetched = true;
            });
          } else {
            throw Exception("올바른 데이터 형식을 찾지 못했습니다.");
          }
        }
      }
    } catch (e) {
      debugPrint('AI 로딩 에러: $e'); 
      setState(() {
        _errorMessage = '데이터를 불러오지 못했습니다.\n네트워크 혹은 API 키 설정을 확인해 주세요.\n(에러: $e)';
      });
    } finally {
      setState(() { _isLoadingAi = false; });
    }
  }

  bool _isUnlocked(String detoxType) {
    final now = DateTime.now();
    final dateKey = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    
    final todayEvents = globalEvents[dateKey] ?? [];

    for (var event in todayEvents) {
      if (event['detoxType'] == detoxType) {
        final timeRange = event['time'] ?? '';
        final parts = timeRange.split('~');
        
        if (parts.length == 2) {
          try {
            final startStr = parts[0].trim();
            final endStr = parts[1].trim();

            final startHour = int.parse(startStr.split(':')[0]);
            final startMin = int.parse(startStr.split(':')[1]);
            final endHour = int.parse(endStr.split(':')[0]);
            final endMin = int.parse(endStr.split(':')[1]);

            final startTime = DateTime(now.year, now.month, now.day, startHour, startMin);
            final endTime = DateTime(now.year, now.month, now.day, endHour, endMin);

            if (now.compareTo(startTime) >= 0 && now.compareTo(endTime) <= 0) {
              return true;
            }
          } catch (e) {
            // 파싱 에러
          }
        }
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final currentTabLabel = _tabLabels[_selectedTab];
    final bool isTabUnlocked = _isUnlocked(currentTabLabel);
    
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final onPrimaryColor = isDark ? Colors.black : Colors.white;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: List.generate(_tabLabels.length, (index) {
              final isSelected = _selectedTab == index;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedTab = index;
                    });
                    _checkAndFetchAiContent(index);
                  },
                  child: Container(
                    color: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _tabLabels[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isSelected ? textColor : Colors.grey.shade500,
                            fontWeight: FontWeight.w300,
                            fontSize: 15,
                            fontFamily: 'CustomFont',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 1,
                          width: 24,
                          color: isSelected ? primaryColor : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),

          // 자물쇠 잠김 화면
          if (!isTabUnlocked)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 80),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline, size: 48, color: Colors.grey.shade500),
                  const SizedBox(height: 16),
                  Text(
                    '지정된 시간이 아닙니다.',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 16,
                      fontWeight: FontWeight.w300,
                      fontFamily: 'CustomFont',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '일정에 등록된 시간에만 열람할 수 있습니다.',
                    style: TextStyle(
                      color: isDark ? Colors.grey.shade700 : Colors.grey.shade400,
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                      fontFamily: 'CustomFont',
                    ),
                  ),
                ],
              ),
            )
          // 에러 발생 시 안내 화면
          else if (_errorMessage.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 16),
              child: Column(
                children: [
                  Icon(Icons.error_outline, size: 40, color: Colors.grey.shade500),
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                      height: 1.5,
                      fontWeight: FontWeight.w300,
                      fontFamily: 'CustomFont',
                    ),
                  ),
                ],
              ),
            )
          // ----------------------------------------------------
          // ✨ [DESIGN UPGRADE] 새로운 감성 로딩 화면 ✨
          // ----------------------------------------------------
          else if (_isLoadingAi)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 80),
              // 플러터의 내장 애니메이션 위젯을 사용하여 '호흡'하는 효과를 줍니다.
              child: AnimatedOpacity(
                opacity: _isLoadingAi ? 1.0 : 0.5, // 로딩 중일 때 선명하게
                duration: const Duration(milliseconds: 800), // 애니메이션 속도
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // 1. 사색을 상징하는 아이콘 (또는 ✨ 같은 이모지)
                      Icon(
                        Icons.spa_outlined, // 혹은 Icons.psychology_outlined
                        size: 60,
                        color: textColor.withOpacity(0.6), // 살짝 투명하게 배경과 조화
                      ),
                      const SizedBox(height: 30),
                      
                      // 2. 감성적인 로딩 멘트
                      Text(
                        '잠시 숨을 고르며 기다려주세요.',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w300,
                          fontFamily: 'CustomFont',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '당신의 시간을 위한 사색의 문장을 엮어내고 있습니다.',
                        style: TextStyle(
                          color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
                          fontSize: 13,
                          fontWeight: FontWeight.w300,
                          fontFamily: 'CustomFont',
                        ),
                      ),
                      
                      const SizedBox(height: 40),
                      // 3. 아주 미니멀한 선형 로딩 바 (앱의 무드를 해치지 않게)
                      SizedBox(
                        width: 100,
                        height: 1, // 아주 얇은 선으로 디자인
                        child: LinearProgressIndicator(
                          backgroundColor: borderColor,
                          valueColor: AlwaysStoppedAnimation<Color>(textColor.withOpacity(0.3)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          // ----------------------------------------------------
          // 자물쇠 풀림 + 로딩 완료
          else ...[
            if (_selectedTab == 0) ...[
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(22.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tabLabels[_selectedTab],
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w300,
                          color: textColor,
                          fontFamily: 'CustomFont',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _aiQuestion.isNotEmpty ? _aiQuestion : '사색 거리를 불러오지 못했습니다.',
                        style: TextStyle(
                          fontSize: 22,
                          height: 1.5,
                          color: textColor,
                          fontWeight: FontWeight.w300,
                          fontFamily: 'CustomFont',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor, width: 1),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: TextField(
                  controller: _journalController,
                  maxLines: 8,
                  style: TextStyle(
                    color: textColor,
                    height: 1.6,
                    fontWeight: FontWeight.w300,
                    fontFamily: 'CustomFont',
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: '여기에 당신의 생각을 길게 적어보세요...',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w300,
                      fontFamily: 'CustomFont',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    final text = _journalController.text.trim();
                    if (text.isNotEmpty) {
                      setState(() {
                        _records.insert(0, text);
                        _journalController.clear();
                      });
                      await _saveRecords();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            '기록이 성공적으로 보관되었습니다.',
                            style: TextStyle(
                              fontFamily: 'CustomFont',
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    '기록하기',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w300,
                      color: onPrimaryColor,
                      fontFamily: 'CustomFont',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _records.length,
                itemBuilder: (context, index) {
                  final record = _records[index];
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 8.0),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      record,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w300,
                        fontFamily: 'CustomFont',
                        fontSize: 15,
                        height: 1.6,
                      ),
                    ),
                  );
                },
              ),
            ] else if (_selectedTab == 1) ...[
              if (_aiBooks.isEmpty)
                Center(child: Padding(
                  padding: const EdgeInsets.only(top: 40.0),
                  child: Text('불러온 책 문단이 없습니다.', style: TextStyle(color: Colors.grey.shade500)),
                ))
              else
                Column(
                  children: [
                    for (var book in _aiBooks)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: borderColor, width: 1),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              book['title'] ?? '',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                                fontFamily: 'CustomFont',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              book['author'] ?? '',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w300,
                                color: Colors.grey.shade500,
                                fontFamily: 'CustomFont',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              book['quote'] ?? '',
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.6,
                                color: textColor,
                                fontWeight: FontWeight.w300,
                                fontFamily: 'CustomFont',
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
            ] else ...[
              if (_aiIssues.isEmpty)
                Center(child: Padding(
                  padding: const EdgeInsets.only(top: 40.0),
                  child: Text('불러온 최신 이슈가 없습니다.', style: TextStyle(color: Colors.grey.shade500)),
                ))
              else
                Column(
                  children: [
                    for (var item in _aiIssues)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: borderColor, width: 1),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['title'] ?? '',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                                fontFamily: 'CustomFont',
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item['summary'] ?? '',
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.4,
                                color: textColor,
                                fontWeight: FontWeight.w300,
                                fontFamily: 'CustomFont',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item['date'] ?? '',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w300,
                                color: Colors.grey.shade500,
                                fontFamily: 'CustomFont',
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ]
        ],
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _dailyNotification = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationSetting();
  }

  Future<void> _loadNotificationSetting() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _dailyNotification = prefs.getBool('dailyNotification') ?? true;
    });
  }

  Future<void> _saveNotificationSetting(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dailyNotification', value);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;
    final primaryColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: cardColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    child: Icon(
                      Icons.person,
                      color: Colors.grey.shade500,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '사용자', 
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w300,
                          color: textColor,
                          fontFamily: 'CustomFont',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '내 계정 관리',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w300,
                          color: Colors.grey.shade500,
                          fontFamily: 'CustomFont',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(color: borderColor, thickness: 1, height: 0),
            ListTile(
              title: Text(
                '매일 디톡스 알림 받기',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w300,
                  color: textColor,
                  fontFamily: 'CustomFont',
                ),
              ),
              trailing: Switch(
                value: _dailyNotification,
                onChanged: (value) {
                  setState(() {
                    _dailyNotification = value;
                  });
                  _saveNotificationSetting(value);
                },
                activeColor: primaryColor,
                inactiveThumbColor: Colors.grey,
                inactiveTrackColor: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            Divider(color: borderColor, thickness: 1, height: 0),
            ListTile(
              title: Text(
                '다크 모드',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w300,
                  color: textColor,
                  fontFamily: 'CustomFont',
                ),
              ),
              trailing: Switch(
                value: isDarkModeNotifier.value,
                onChanged: (value) async {
                  isDarkModeNotifier.value = value;
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('isDarkMode', value);
                },
                activeColor: primaryColor,
                inactiveThumbColor: Colors.grey,
                inactiveTrackColor: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            Divider(color: borderColor, thickness: 1, height: 0),
            ListTile(
              title: Text(
                '공지사항',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w300,
                  color: textColor,
                  fontFamily: 'CustomFont',
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              onTap: () {},
            ),
            Divider(color: borderColor, thickness: 1, height: 0),
            ListTile(
              title: Text(
                '버전 정보 (v1.0.0)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w300,
                  color: textColor,
                  fontFamily: 'CustomFont',
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              onTap: () {},
            ),
            Divider(color: borderColor, thickness: 1, height: 0),
            ListTile(
              title: Text(
                '로그아웃',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w300,
                  color: textColor,
                  fontFamily: 'CustomFont',
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              onTap: () {},
            ),
            Divider(color: borderColor, thickness: 1, height: 0),
          ],
        ),
      ),
    );
  }
}