
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const StudentApp());
}

class StudentApp extends StatelessWidget {
  const StudentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Student CRUD API',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const StudentPage(),
    );
  }
}

class StudentPage extends StatefulWidget {
  const StudentPage({super.key});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  final String api = 'https://dummyjson.com/users';

  List<Map<String, dynamic>> students = [];

  bool loading = false;
  bool saving = false;
  final Set<int> deletingIds = {};

  @override
  void initState() {
    super.initState();
    getStudents();
  }

  // READ: Mengambil data mahasiswa dari API
  Future<void> getStudents() async {
    setState(() => loading = true);

    try {
      final response = await http.get(Uri.parse(api));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);

        setState(() {
          students = List<Map<String, dynamic>>.from(
            result['users'],
          );
        });
      } else {
        showMessage('Gagal mengambil data: ${response.statusCode}');
      }
    } catch (e) {
      showMessage('Kesalahan koneksi: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  // CREATE: Menambahkan mahasiswa
  Future<void> addStudent(String name, String email) async {
    setState(() => saving = true);

    try {
      final response = await http.post(
        Uri.parse('$api/add'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'firstName': name,
          'lastName': '',
          'email': email,
        }),
      );

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        final newStudent = jsonDecode(response.body);

        setState(() {
          students.insert(
            0,
            Map<String, dynamic>.from(newStudent),
          );
        });

        showMessage('Mahasiswa berhasil ditambahkan');
      } else {
        showMessage('Gagal menambahkan: ${response.statusCode}');
      }
    } catch (e) {
      showMessage('Kesalahan saat menambahkan data: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  // UPDATE: Mengubah data mahasiswa
  Future<void> updateStudent(
    int id,
    String name,
    String email,
  ) async {
    setState(() => saving = true);

    try {
      final response = await http.put(
        Uri.parse('$api/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'firstName': name,
          'email': email,
        }),
      );

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        setState(() {
          final index = students.indexWhere(
            (student) => student['id'] == id,
          );

          if (index != -1) {
            students[index]['firstName'] = name;
            students[index]['email'] = email;
          }
        });

        showMessage('Data mahasiswa berhasil diperbarui');
      } else {
        showMessage('Gagal memperbarui: ${response.statusCode}');
      }
    } catch (e) {
      showMessage('Kesalahan saat memperbarui data: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  // DELETE: Menghapus data mahasiswa
  Future<void> deleteStudent(int id) async {
    setState(() => deletingIds.add(id));

    try {
      final response = await http.delete(
        Uri.parse('$api/$id'),
      );

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        setState(() {
          students.removeWhere(
            (student) => student['id'] == id,
          );
        });

        showMessage('Data mahasiswa berhasil dihapus');
      } else {
        showMessage('Gagal menghapus: ${response.statusCode}');
      }
    } catch (e) {
      showMessage('Kesalahan saat menghapus data: $e');
    } finally {
      if (mounted) {
        setState(() => deletingIds.remove(id));
      }
    }
  }

  // FORM TAMBAH DAN EDIT
  Future<void> showStudentForm({
    Map<String, dynamic>? student,
  }) async {
    final nameController = TextEditingController(
      text: student?['firstName'] ?? '',
    );

    final emailController = TextEditingController(
      text: student?['email'] ?? '',
    );

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            student == null
                ? 'Tambah Mahasiswa'
                : 'Edit Mahasiswa',
          ),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 350,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Mahasiswa',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Email wajib diisi';
                      }
                      if (!RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(value.trim())) {
                        return 'Format email tidak valid';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      final name = nameController.text.trim();
      final email = emailController.text.trim();

      if (student == null) {
        await addStudent(name, email);
      } else {
        await updateStudent(
          student['id'],
          name,
          email,
        );
      }
    }

    nameController.dispose();
    emailController.dispose();
  }

  // KONFIRMASI HAPUS
  Future<void> confirmDelete(int id, String name) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Mahasiswa?'),
        content: Text('Apakah kamu yakin ingin menghapus $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (result == true) {
      await deleteStudent(id);
    }
  }

  // NOTIFIKASI
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Student CRUD API',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loading ? null : getStudents,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : students.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.people_outline,
                        size: 65,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 10),
                      const Text('Belum ada data mahasiswa'),
                      TextButton(
                        onPressed: getStudents,
                        child: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: getStudents,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: students.length,
                    itemBuilder: (context, index) {
                      final student = students[index];

                      final name =
                          '${student['firstName'] ?? ''} '
                          '${student['lastName'] ?? ''}'.trim();

                      final email = student['email'] ?? '-';
                      final id = student['id'] as int;

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(10),
                          leading: CircleAvatar(
                            backgroundColor: Colors.indigo.shade100,
                            child: Text(
                              name.isNotEmpty
                                  ? name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: Colors.indigo,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(email),
                          trailing: Wrap(
                            spacing: 0,
                            children: [
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.orange,
                                ),
                                onPressed: saving
                                    ? null
                                    : () => showStudentForm(
                                          student: student,
                                        ),
                              ),
                              IconButton(
                                tooltip: 'Hapus',
                                icon: deletingIds.contains(id)
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                onPressed: deletingIds.contains(id)
                                    ? null
                                    : () => confirmDelete(id, name),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: saving ? null : () => showStudentForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
    );
  }
}
