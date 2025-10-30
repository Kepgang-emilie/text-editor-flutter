// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

// Point d'entrée de l'application
void main() {
  runApp(const NotesApp());
}

// ==================== MODÈLES DE DONNÉES ====================

/// Modèle représentant une note avec tous ses attributs
class Note {
  String id; // Identifiant unique de la note
  String title; // Titre de la note
  String content; // Contenu textuel de la note
  String category; // Catégorie à laquelle appartient la note
  DateTime createdAt; // Date de création
  DateTime updatedAt; // Date de dernière modification
  String? imagePath; // Chemin optionnel vers une image associée
  Color textColor; // Couleur du texte
  String fontFamily; // Police de caractères utilisée
  double fontSize; // Taille de la police

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    required this.createdAt,
    required this.updatedAt,
    this.imagePath,
    this.textColor = Colors.black87,
    this.fontFamily = 'Roboto',
    this.fontSize = 16.0,
  });

  /// Convertit l'objet Note en Map pour le stockage JSON
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'category': category,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'imagePath': imagePath,
        'textColor': textColor.value, // Stocke la valeur entière de la couleur
        'fontFamily': fontFamily,
        'fontSize': fontSize,
      };

  /// Crée un objet Note à partir d'un Map JSON
  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'],
        title: json['title'],
        content: json['content'],
        category: json['category'] ?? 'Non classé',
        createdAt: DateTime.parse(json['createdAt']),
        updatedAt: DateTime.parse(json['updatedAt']),
        imagePath: json['imagePath'],
        textColor: Color(json['textColor'] ?? Colors.black87.value),
        fontFamily: json['fontFamily'] ?? 'Roboto',
        fontSize: json['fontSize'] ?? 16.0,
      );
}

/// Modèle représentant une catégorie avec son style visuel
class Category {
  String id; // Identifiant unique de la catégorie
  String name; // Nom de la catégorie
  IconData icon; // Icône représentative
  Color color; // Couleur associée

  Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}

// ==================== STOCKAGE DES DONNÉES ====================

/// Classe responsable de la persistance des notes avec SharedPreferences
class NotesStorage {
  static const String _notesKey = 'notes_v2'; // Clé de stockage versionnée

  /// Charge toutes les notes depuis le stockage local
  static Future<List<Note>> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final String? notesJson = prefs.getString(_notesKey);
    if (notesJson == null) return [];

    final List<dynamic> decoded = jsonDecode(notesJson);
    return decoded.map((json) => Note.fromJson(json)).toList();
  }

  /// Sauvegarde toutes les notes dans le stockage local
  static Future<void> saveNotes(List<Note> notes) async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(notes.map((n) => n.toJson()).toList());
    await prefs.setString(_notesKey, encoded);
  }
}

// ==================== APPLICATION PRINCIPALE ====================

/// Widget racine de l'application
class NotesApp extends StatelessWidget {
  const NotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mes Notes',
      debugShowCheckedModeBanner: false, // Cache la bannière de debug
      theme: ThemeData(
        useMaterial3: true, // Utilise Material Design 3
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFB300), // Couleur jaune/or principale
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5), // Gris très clair
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF5F5F5),
          elevation: 0, // Pas d'ombre sous l'AppBar
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Colors.black87,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          iconTheme: IconThemeData(color: Colors.black87),
        ),
      ),
      home: const NotesListScreen(),
    );
  }
}

// ==================== ÉCRAN LISTE DES NOTES ====================

class NotesListScreen extends StatefulWidget {
  const NotesListScreen({super.key});

  @override
  State<NotesListScreen> createState() => _NotesListScreenState();
}

class _NotesListScreenState extends State<NotesListScreen> {
  List<Note> _notes = []; // Liste de toutes les notes
  bool _isLoading = true; // Indicateur de chargement
  final TextEditingController _searchController = TextEditingController();
  int _currentIndex = 0; // Index de l'onglet actif dans la barre de navigation

  // Liste des catégories prédéfinies avec leurs styles
  final List<Category> _categories = [
    Category(
      id: 'travail',
      name: 'Travail',
      icon: Icons.work_outline,
      color: Colors.blue,
    ),
    Category(
      id: 'personnel',
      name: 'Personnel',
      icon: Icons.person_outline,
      color: Colors.green,
    ),
    Category(
      id: 'idees',
      name: 'Idées de projets',
      icon: Icons.lightbulb_outline,
      color: Colors.orange,
    ),
    Category(
      id: 'courses',
      name: 'Listes de courses',
      icon: Icons.shopping_cart_outlined,
      color: Colors.purple,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadNotes(); // Charge les notes au démarrage
  }

  /// Charge les notes depuis le stockage et met à jour l'interface
  Future<void> _loadNotes() async {
    final notes = await NotesStorage.loadNotes();
    setState(() {
      _notes = notes;
      // Trie par date de modification décroissante (plus récent en premier)
      _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      _isLoading = false;
    });
  }

  /// Sauvegarde les notes dans le stockage local
  Future<void> _saveNotes() async {
    await NotesStorage.saveNotes(_notes);
  }

  /// Navigue vers l'écran de création d'une nouvelle note
  void _addNote() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NoteEditorScreen(categories: _categories),
      ),
    );

    // Si une note a été créée, l'ajoute à la liste
    if (result != null && result is Note) {
      setState(() {
        _notes.insert(0, result); // Insère en première position
      });
      _saveNotes();
    }
  }

  /// Navigue vers l'écran d'édition d'une note existante
  void _editNote(Note note) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            NoteEditorScreen(note: note, categories: _categories),
      ),
    );

    // Si la note a été modifiée, met à jour la liste
    if (result != null && result is Note) {
      final index = _notes.indexWhere((n) => n.id == note.id);
      if (index != -1) {
        setState(() {
          _notes[index] = result;
          _notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        });
        _saveNotes();
      }
    }
  }

  /// Supprime une note avec option d'annulation
  void _deleteNote(Note note) {
    final index = _notes.indexWhere((n) => n.id == note.id);
    if (index != -1) {
      setState(() {
        _notes.removeAt(index);
      });
      _saveNotes();

      // Affiche un SnackBar avec option d'annulation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Note supprimée'),
          action: SnackBarAction(
            label: 'Annuler',
            onPressed: () {
              setState(() {
                _notes.insert(index, note); // Restaure la note
              });
              _saveNotes();
            },
          ),
        ),
      );
    }
  }

  /// Formate une date de manière lisible (Aujourd'hui, Hier, ou date complète)
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return "Aujourd'hui";
    } else if (difference.inDays == 1) {
      return 'Hier';
    } else {
      return '${date.day} ${_getMonthName(date.month)} ${date.year}';
    }
  }

  /// Retourne le nom du mois en français
  String _getMonthName(int month) {
    const months = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre'
    ];
    return months[month - 1];
  }

  /// Compte le nombre de notes par catégorie
  Map<String, int> _getCategoryCounts() {
    final counts = <String, int>{};
    for (var note in _notes) {
      counts[note.category] = (counts[note.category] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentIndex == 0 ? 'Mes Notes' : 'Catégories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () {}, // Menu des options (à implémenter)
          ),
        ],
      ),
      // Affiche l'onglet correspondant à l'index sélectionné
      body: _currentIndex == 0 ? _buildNotesTab() : _buildCategoriesTab(),
      // Bouton flottant adapté selon l'onglet actif
      floatingActionButton: FloatingActionButton(
        onPressed: _currentIndex == 0 ? _addNote : _addCategory,
        backgroundColor: const Color(0xFFFFB300),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      // Barre de navigation inférieure avec 3 onglets
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: const Color(0xFFFFB300),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.note_outlined),
            activeIcon: Icon(Icons.note),
            label: 'Notes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.folder_outlined),
            activeIcon: Icon(Icons.folder),
            label: 'Catégories',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }

  /// Construit l'onglet des notes
  Widget _buildNotesTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // Barre de recherche en haut
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Rechercher une note...',
              hintStyle: TextStyle(color: Colors.grey[400]),
              prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),

        // Liste des notes ou message si vide
        Expanded(
          child: _notes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.note_add_outlined,
                          size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text(
                        'Aucune note',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _notes.length,
                  itemBuilder: (context, index) {
                    final note = _notes[index];
                    return _buildNoteCard(note);
                  },
                ),
        ),
      ],
    );
  }

  /// Construit une carte représentant une note
  Widget _buildNoteCard(Note note) {
    final hasImage = note.imagePath != null && note.imagePath!.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias, // Pour que l'image respecte les coins
      child: InkWell(
        onTap: () => _editNote(note),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Affiche l'image si elle existe
            if (hasImage)
              Hero(
                tag: 'note_image_${note.id}', // Animation Hero entre écrans
                child: Image.file(
                  File(note.imagePath!),
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 180,
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(Icons.broken_image, size: 50),
                      ),
                    );
                  },
                ),
              ),
            // Contenu de la carte (titre, texte, date)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title.isEmpty ? 'Sans titre' : note.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    note.content,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _formatDate(note.updatedAt),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construit l'onglet des catégories
  Widget _buildCategoriesTab() {
    final categoryCounts = _getCategoryCounts();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _categories.length,
      itemBuilder: (context, index) {
        final category = _categories[index];
        final count = categoryCounts[category.name] ?? 0;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF9E6), // Jaune très pâle
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                category.icon,
                color: const Color(0xFFFFB300),
                size: 28,
              ),
            ),
            title: Text(
              category.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            subtitle: Text(
              '$count note${count > 1 ? 's' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () {}, // Édition de catégorie (à implémenter)
                  color: Colors.grey[600],
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () {}, // Suppression de catégorie (à implémenter)
                  color: Colors.red[400],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Fonction pour ajouter une nouvelle catégorie (à implémenter)
  void _addCategory() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ajout de catégorie à implémenter')),
    );
  }
}

// ==================== ÉCRAN D'ÉDITION DE NOTE ====================

class NoteEditorScreen extends StatefulWidget {
  final Note? note; // Note existante (null si création)
  final List<Category> categories; // Liste des catégories disponibles

  const NoteEditorScreen({super.key, this.note, required this.categories});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late String _selectedCategory;
  bool _hasChanges = false; // Indique si des modifications ont été faites
  
  // États de formatage du texte
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;
  
  // États pour la police et la couleur
  late Color _selectedTextColor;
  late String _selectedFontFamily;
  late double _selectedFontSize;
  String? _imagePath; // Chemin de l'image attachée

  final ImagePicker _picker = ImagePicker();

  // Liste des polices disponibles
  final List<String> _fontFamilies = [
    'Roboto',
    'Arial',
    'Times New Roman',
    'Courier New',
    'Georgia',
    'Verdana',
  ];

  // Liste des couleurs prédéfinies pour le texte
  final List<Color> _textColors = [
    Colors.black87,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    const Color(0xFFFFB300), // Jaune
    Colors.pink,
  ];

  @override
  void initState() {
    super.initState();
    // Initialise les contrôleurs avec les valeurs existantes ou vides
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController =
        TextEditingController(text: widget.note?.content ?? '');
    _selectedCategory = widget.note?.category ?? 'Non classé';
    _imagePath = widget.note?.imagePath;
    _selectedTextColor = widget.note?.textColor ?? Colors.black87;
    _selectedFontFamily = widget.note?.fontFamily ?? 'Roboto';
    _selectedFontSize = widget.note?.fontSize ?? 16.0;

    // Écoute les changements pour activer l'indicateur de modifications
    _titleController.addListener(() => setState(() => _hasChanges = true));
    _contentController.addListener(() => setState(() => _hasChanges = true));
  }

  @override
  void dispose() {
    // Libère les ressources des contrôleurs
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  /// Sélectionne une image depuis la galerie ou l'appareil photo
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source);

      if (pickedFile != null) {
        // Copie l'image dans le dossier de l'application
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = DateTime.now().millisecondsSinceEpoch.toString();
        final savedImage = await File(pickedFile.path)
            .copy('${appDir.path}/$fileName.jpg');

        setState(() {
          _imagePath = savedImage.path;
          _hasChanges = true;
        });
      }
    } catch (e) {
      _showSnackBar("Erreur lors du choix de l'image: $e");
    }
  }

  /// Affiche un dialogue pour choisir la source de l'image
  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library, color: Color(0xFFFFB300)),
              title: const Text('Galerie'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Color(0xFFFFB300)),
              title: const Text('Appareil photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            if (_imagePath != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Supprimer l\'image'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _imagePath = null;
                    _hasChanges = true;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Affiche un sélecteur de couleur pour le texte
  void _showColorPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choisir une couleur'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _textColors.map((color) {
            return InkWell(
              onTap: () {
                setState(() {
                  _selectedTextColor = color;
                  _hasChanges = true;
                });
                Navigator.pop(context);
              },
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _selectedTextColor == color
                        ? Colors.black
                        : Colors.transparent,
                    width: 3,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  /// Affiche un sélecteur de police
  void _showFontPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choisir une police'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _fontFamilies.map((font) {
            return ListTile(
              title: Text(
                font,
                style: TextStyle(fontFamily: font),
              ),
              trailing: _selectedFontFamily == font
                  ? const Icon(Icons.check, color: Color(0xFFFFB300))
                  : null,
              onTap: () {
                setState(() {
                  _selectedFontFamily = font;
                  _hasChanges = true;
                });
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  /// Sauvegarde la note et retourne à l'écran précédent
  void _saveNote() {
    final now = DateTime.now();
    final note = Note(
      id: widget.note?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      category: _selectedCategory,
      createdAt: widget.note?.createdAt ?? now,
      updatedAt: now,
      imagePath: _imagePath,
      textColor: _selectedTextColor,
      fontFamily: _selectedFontFamily,
      fontSize: _selectedFontSize,
    );
    Navigator.pop(context, note);
  }

  /// Gère la fermeture de l'écran avec confirmation si modifications
  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;

    final shouldPop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Quitter sans enregistrer ?'),
        content: const Text('Vos modifications seront perdues.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
    return shouldPop ?? false;
  }

  /// Affiche un message temporaire en bas de l'écran
  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop, // Intercepte le bouton retour
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (await _onWillPop()) {
                Navigator.pop(context);
              }
            },
          ),
          title: Text(widget.note == null ? 'Nouvelle note' : 'Modifier la note'),
          actions: [
            // Bouton pour ajouter/modifier l'image
            IconButton(
              icon: Icon(
                _imagePath == null
                    ? Icons.add_photo_alternate_outlined
                    : Icons.photo,
                color: const Color(0xFFFFB300),
              ),
              onPressed: _showImagePicker,
              tooltip: 'Ajouter une image',
            ),
            // Bouton pour enregistrer la note
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _saveNote,
              color: const Color(0xFFFFB300),
              tooltip: 'Enregistrer',
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Affichage de l'image si elle existe
                    if (_imagePath != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Hero(
                          tag: 'note_image_${widget.note?.id ?? ''}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(_imagePath!),
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),

                    // Champ titre
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        hintText: 'Titre',
                        hintStyle: TextStyle(
                          color: Colors.grey,
                          fontSize: 24,
                          fontWeight: FontWeight.w500,
                        ),
                        border: InputBorder.none,
                      ),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sélecteur de catégorie avec menu déroulant
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButton<String>(
                        value: _selectedCategory,
                        isExpanded: true,
                        underline: const SizedBox(), // Supprime la ligne par défaut
                        icon: const Icon(Icons.keyboard_arrow_down),
                        items: [
                          'Non classé',
                          ...widget.categories.map((c) => c.name)
                        ].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() {
                              _selectedCategory = newValue;
                              _hasChanges = true;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Champ de contenu de la note avec formatage appliqué
                    TextField(
                      controller: _contentController,
                      decoration: const InputDecoration(
                        hintText: 'Commencez à écrire...',
                        hintStyle: TextStyle(
                          color: Colors.grey,
                          fontSize: 16,
                        ),
                        border: InputBorder.none,
                      ),
                      style: TextStyle(
                        fontSize: _selectedFontSize,
                        color: _selectedTextColor,
                        fontFamily: _selectedFontFamily,
                        height: 1.5,
                        fontWeight: _isBold ? FontWeight.bold : FontWeight.normal,
                        fontStyle: _isItalic ? FontStyle.italic : FontStyle.normal,
                        decoration: _isUnderline
                            ? TextDecoration.underline
                            : TextDecoration.none,
                      ),
                      maxLines: null, // Permet plusieurs lignes
                      keyboardType: TextInputType.multiline,
                    ),
                  ],
                ),
              ),
            ),

            // Barre d'outils de formatage en bas de l'écran
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Colors.grey[200]!),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    // Bouton Gras
                    _buildFormatButton(
                      icon: Icons.format_bold,
                      isActive: _isBold,
                      onTap: () => setState(() => _isBold = !_isBold),
                      tooltip: 'Gras',
                    ),
                    const SizedBox(width: 4),
                    
                    // Bouton Italique
                    _buildFormatButton(
                      icon: Icons.format_italic,
                      isActive: _isItalic,
                      onTap: () => setState(() => _isItalic = !_isItalic),
                      tooltip: 'Italique',
                    ),
                    const SizedBox(width: 4),
                    
                    // Bouton Souligné
                    _buildFormatButton(
                      icon: Icons.format_underline,
                      isActive: _isUnderline,
                      onTap: () => setState(() => _isUnderline = !_isUnderline),
                      tooltip: 'Souligné',
                    ),
                    const SizedBox(width: 4),
                    
                    // Bouton Liste à puces
                    _buildFormatButton(
                      icon: Icons.format_list_bulleted,
                      isActive: false,
                      onTap: () {
                        // Insère une puce au début de la ligne
                        final text = _contentController.text;
                        final selection = _contentController.selection;
                        final newText = text.substring(0, selection.start) +
                            '• ' +
                            text.substring(selection.start);
                        _contentController.value = TextEditingValue(
                          text: newText,
                          selection: TextSelection.collapsed(
                            offset: selection.start + 2,
                          ),
                        );
                      },
                      tooltip: 'Liste à puces',
                    ),
                    
                    // Séparateur vertical
                    Container(
                      height: 30,
                      width: 1,
                      color: Colors.grey[300],
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    
                    // Bouton Sélecteur de police
                    _buildFormatButton(
                      icon: Icons.font_download,
                      isActive: false,
                      onTap: _showFontPicker,
                      tooltip: 'Police: $_selectedFontFamily',
                    ),
                    const SizedBox(width: 4),
                    
                    // Bouton Augmenter la taille de police
                    _buildFormatButton(
                      icon: Icons.text_increase,
                      isActive: false,
                      onTap: () {
                        setState(() {
                          if (_selectedFontSize < 32) {
                            _selectedFontSize += 2;
                            _hasChanges = true;
                          }
                        });
                      },
                      tooltip: 'Augmenter',
                    ),
                    const SizedBox(width: 4),
                    
                    // Bouton Diminuer la taille de police
                    _buildFormatButton(
                      icon: Icons.text_decrease,
                      isActive: false,
                      onTap: () {
                        setState(() {
                          if (_selectedFontSize > 10) {
                            _selectedFontSize -= 2;
                            _hasChanges = true;
                          }
                        });
                      },
                      tooltip: 'Diminuer',
                    ),
                    
                    // Séparateur vertical
                    Container(
                      height: 30,
                      width: 1,
                      color: Colors.grey[300],
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    
                    // Bouton Sélecteur de couleur
                    Tooltip(
                      message: 'Couleur du texte',
                      child: InkWell(
                        onTap: _showColorPicker,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                Icons.format_color_text,
                                size: 24,
                                color: Colors.black54,
                              ),
                              Positioned(
                                bottom: 0,
                                child: Container(
                                  width: 24,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: _selectedTextColor,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construit un bouton de formatage stylisé
  Widget _buildFormatButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive
                ? const Color(0xFFFFB300).withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: isActive
                ? Border.all(color: const Color(0xFFFFB300), width: 1.5)
                : null,
          ),
          child: Icon(
            icon,
            size: 24,
            color: isActive ? const Color(0xFFFFB300) : Colors.black54,
          ),
        ),
      ),
    );
  }
}