import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:ytsync/main.dart';
import '../util.dart';
import 'homepage.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

bool isTeacher(Map<String, dynamic> data) {
  return data.containsKey("teacher") && data["teacher"] == "";
}

List<String> getRepClasses(Map<String, dynamic> data) {
  return data.entries
      .where((e) => e.value == "" && e.key != "teacher")
      .map((e) => e.key)
      .toList();
}

bool canAddAnnouncement(Map<String, dynamic> data) {
  return isTeacher(data) || getRepClasses(data).isNotEmpty;
}

class AddAnnouncementPage extends StatefulWidget {
  final HomePageState homePageState;
  final List<String> availableClasses;
  final List<String> selectedClasses;
  final HashMap<String, String> displayClasses;

  const AddAnnouncementPage({
    super.key,
    required this.homePageState,
    required this.availableClasses,
    required this.selectedClasses,
    required this.displayClasses,
  });

  @override
  AddAnnouncementPageState createState() => AddAnnouncementPageState();
}

class AddAnnouncementPageState extends State<AddAnnouncementPage> {
  Map<String, dynamic> roles = {};
  bool isTeacherRole = false;
  List<String> repClasses = [];
  bool loadedRoles = false;
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dateController = TextEditingController();
  DateTime? _selectedDueDate;

  String? _selectedClass;

  Future<void> loadRoles() async {
    var doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(account.uuid)
        .get();

    if (doc.exists) {
      roles = doc.data()!;
      isTeacherRole = isTeacher(roles);
      repClasses = getRepClasses(roles);
    }

    loadedRoles = true;
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    loadRoles().then((_) {
      if (!isTeacherRole && repClasses.isEmpty) {
        // Use your custom showSnackBar function
        showSnackBar(context, "You do not have permission to add announcements.");

        // Optional: go back automatically after 3 seconds
        Future.delayed(const Duration(seconds: 0), () {
          if (mounted) Navigator.pop(context);
        });
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Color getAccent() {
    if (appState.selectedTheme == 'ytss') {
      return const Color(0xFFFFC700);
    } else if (appState.selectedTheme == 'light') {
      return const Color(0xFF0070D1);
    } else {
      return Colors.white;
    }
  }

  Color getInputColor(BuildContext context) {
    final theme = Theme.of(context);
    if (appState.selectedTheme == 'ytss') {
      return Colors.black;
    } else if (appState.selectedTheme == 'light') {
      return theme.textTheme.bodyMedium?.color ?? Colors.black87;
    } else {
      return Colors.white.withOpacity(0.95);
    }
  }

  Color getCardColor(BuildContext context) {
    final theme = Theme.of(context);
    return theme.cardColor;
  }

  Future<void> handleSubmit() async {
    var clazz = _selectedClass;
    var pickedDate = includeDeadline ? _selectedDueDate : null;

    if (_titleController.text.isEmpty || clazz == null) {
      showSnackBar(context, "Please fill all fields.");
      return;
    }

    if (includeDeadline && _selectedDueDate == null) {
      showSnackBar(context, "Please select a deadline.");
      return;
    }

    bool ok = await widget.homePageState.addAnnouncement(
      _titleController.text,
      clazz,
      pickedDate,
      DateTime.now(),
      _descriptionController.text,
      account.uuid,
      true, // always public
    );

    if (!mounted) return;

    if (ok) {
      Navigator.pop(context);
      showSnackBar(
        context,
        "Announcement published successfully!",
      );
    } else {
      showSnackBar(
        context,
        "Failed to send data. Check your internet.",
      );
    }
  }

  BoxDecoration themedBackground(BuildContext context) {
    final theme = Theme.of(context);

    if (appState.selectedTheme == 'ytss') {
      return const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.fromARGB(255, 3, 0, 47),
            Color.fromARGB(255, 32, 16, 255),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );
    } else {
      return BoxDecoration(
        color: theme.brightness == Brightness.light && appState.selectedTheme != 'ytss'
            ? Colors.grey[200]
            : theme.brightness == Brightness.dark
                ? Colors.grey[900]
                : null,
      );
    }
  }

  OutlineInputBorder buildBorder(BuildContext context) {
    final theme = Theme.of(context);
    Color borderColor;
    if (appState.selectedTheme == 'ytss') {
      borderColor = const Color.fromARGB(255, 181, 181, 181);
    } else if (appState.selectedTheme == 'light') {
      borderColor = const Color(0xFF0070D1);
    } else {
      borderColor = Colors.white.withOpacity(0.8);
    }

    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: borderColor, width: 1.5),
    );
  }

  InputDecoration themedInput(
    BuildContext context,
    String label,
    IconData icon, {
    String? hint,
    Widget? suffixIcon, // add this
  }) {
    final theme = Theme.of(context);
    final fill = getCardColor(context);
    final labelColor = appState.selectedTheme == 'ytss'
        ? Colors.black
        : appState.selectedTheme == 'light'
            ? const Color(0xFF0070D1)
            : Colors.grey[300]!;

    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon,
          color: appState.selectedTheme == 'ytss'
              ? const Color.fromARGB(255, 17, 6, 161)
              : getAccent()),
      suffixIcon: suffixIcon, // <-- add this line
      labelStyle: TextStyle(
        color: labelColor,
        fontFamily: "montserrat",
      ),
      filled: true,
      fillColor: fill,
      enabledBorder: buildBorder(context),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: appState.selectedTheme == 'ytss'
              ? const Color(0xFFFFC700)
              : theme.brightness == Brightness.dark
                  ? Colors.white
                  : const Color(0xFF0070D1),
          width: 2.0,
        ),
      ),
      border: buildBorder(context),
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
    );
  }

  bool includeDeadline = false;

  @override
  Widget build(BuildContext context) {
    if (!loadedRoles) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    List<String> classOptions = (isTeacherRole ? getRepClasses(roles) : repClasses);
    if (classOptions.isEmpty && widget.selectedClasses.isNotEmpty) {
      classOptions = widget.selectedClasses;
    }

    if (_selectedClass == null) {
      if (widget.selectedClasses.isNotEmpty) {
        _selectedClass = widget.selectedClasses.first;
      } else if (repClasses.isNotEmpty || getRepClasses(roles).isNotEmpty) {
        _selectedClass = isTeacherRole ? getRepClasses(roles).first : repClasses.first;
      }
    }

    final theme = Theme.of(context);
    final isPhone = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: themedBackground(context),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Stack(
                    children: [
                      Text(
                        "Add Announcement",
                        style: TextStyle(
                          fontFamily: "montserrat",
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          foreground: Paint()
                            ..style = PaintingStyle.stroke
                            ..strokeWidth = 4
                            ..color = appState.selectedTheme == 'ytss'
                                ? const Color.fromARGB(255, 0, 0, 0)
                                : appState.selectedTheme == 'light'
                                    ? const Color.fromARGB(255, 255, 255, 255)
                                    : const Color.fromARGB(255, 89, 89, 89),
                        ),
                      ),
                      Text(
                        "Add Announcement",
                        style: TextStyle(
                          fontFamily: "montserrat",
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: appState.selectedTheme == 'ytss'
                              ? const Color(0xFFFFC700)
                              : appState.selectedTheme == 'light'
                                  ? const Color(0xFF0070D1)
                                  : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height * 0.6,
                  ),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: getCardColor(context),
                    border: Border.all(
                      color: appState.selectedTheme == 'ytss'
                          ? Colors.grey[300]!
                          : appState.selectedTheme == 'light'
                              ? const Color(0xFF0070D1)
                              : Colors.white.withOpacity(0.8),
                      width: 3.0,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 4),

                      // Title field
                      TextField(
                        controller: _titleController,
                        style: TextStyle(
                          fontFamily: "montserrat",
                          color: getInputColor(context),
                        ),
                        decoration: themedInput(context, "Title", Icons.title),
                      ),
                      const SizedBox(height: 16),

                      // Class Picker
                      DropdownButtonFormField<String>(
                        decoration: themedInput(context, "Class", Icons.class_),
                        value: _selectedClass,
                        dropdownColor: getCardColor(context),
                        style: TextStyle(
                          fontFamily: "montserrat",
                          color: getInputColor(context),
                        ),
                        items: classOptions.map((className) {
                          return DropdownMenuItem(
                            value: className,
                            child: Text(
                              widget.displayClasses[className] ?? className,
                              style: TextStyle(
                                fontFamily: "montserrat",
                                color: getInputColor(context),
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => _selectedClass = value);
                        },
                      ),
                      const SizedBox(height: 16),

                      // Description
                      TextField(
                        controller: _descriptionController,
                        style: TextStyle(
                          fontFamily: "montserrat",
                          color: getInputColor(context),
                        ),
                        maxLines: 4,
                        decoration: themedInput(context, "Description", Icons.description),
                      ),

                      const SizedBox(height: 16),

                      // ✅ Include Deadline toggle
                      Row(
                        children: [
                          Checkbox(
                            value: includeDeadline,
                            onChanged: (value) {
                              setState(() {
                                includeDeadline = value ?? false;

                                // Reset if unchecked
                                if (!includeDeadline) {
                                  _selectedDueDate = null;
                                  _dateController.clear();
                                }
                              });
                            },
                            activeColor: getAccent(),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "Include Deadline?",
                            style: TextStyle(
                              fontFamily: "montserrat",
                              color: getInputColor(context),
                            ),
                          ),
                        ],
                      ),

                      // ✅ Show date picker ONLY if enabled
                      if (includeDeadline) ...[
                        const SizedBox(height: 12),

                        TextField(
                          controller: _dateController,
                          readOnly: true,
                          style: TextStyle(
                            fontFamily: "montserrat",
                            color: getInputColor(context),
                          ),
                          decoration: themedInput(
                            context,
                            "Deadline",
                            Icons.calendar_today,
                            hint: "Tap to select",
                            suffixIcon: Icon(Icons.calendar_today, color: appState.selectedTheme == "ytss"? const Color.fromARGB(255, 17, 6, 161) : getAccent()),
                          ),
                          onTap: () async {
                            DateTime? picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDueDate ?? DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2100),
                            );

                            if (picked != null) {
                              setState(() {
                                _selectedDueDate = picked;
                                _dateController.text = dateFormatDateTime(picked);
                              });
                            }
                          },
                        ),
                      ],

                      const SizedBox(height: 20),

                      // Submit button
                      ElevatedButton(
                        onPressed: (!isTeacherRole && repClasses.isEmpty) ? null : handleSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: getAccent(),
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: isPhone ? 12 : 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          "Publish",
                          style: TextStyle(
                            fontFamily: "montserrat",
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: appState.selectedTheme == "light"? Colors.white : Colors.black,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          "Go back.",
                          style: TextStyle(
                            fontFamily: "montserrat",
                            decoration: TextDecoration.underline,
                            color: appState.selectedTheme == 'ytss'
                                ? Colors.black
                                : theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ),
                  ],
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