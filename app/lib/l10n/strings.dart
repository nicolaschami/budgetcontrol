// The texts of the app in English, Spanish and French (owner 2026-12-13). The language follows the phone; it can be
// changed in Settings. tr('key') gives the text of the chosen language (English when a key is missing).
// C# comparison: a resource file (.resx) per language + a small Resources.GetString(key).

const Map<String, Map<String, String>> _t = {
  'en': {
    'app': 'BudgetControle', 'hello': 'Hello', 'spent': 'Spent this month', 'of': 'of', 'left': 'Left',
    'daysLeft': '{n} days to go', 'near': 'You have used {p}% of your budget', 'exceeded': 'You have exceeded your monthly budget',
    'overBy': 'Over by', 'byCat': 'By category', 'recent': 'Recent', 'noExpenses': 'No expenses yet this month.\nScan your first receipt!',
    'scan': 'Scan receipt', 'camera': 'Take a photo', 'gallery': 'From the gallery', 'manual': 'Add without receipt',
    'reading': 'Reading the receipt…', 'newExpense': 'New expense', 'totalFound': 'Total found on the receipt',
    'totalCheck': 'Please check the amount', 'noTotal': 'No total found: type the amount', 'amount': 'Amount',
    'tapFix': 'Tap to correct', 'store': 'Store', 'date': 'Date', 'note': 'Note', 'chooseCat': 'Choose a category',
    'save': 'Save expense', 'saved': 'Expense saved', 'needCat': 'Choose a category', 'needAmount': 'Type the amount',
    'expense': 'Expense', 'receipt': 'Receipt photo', 'noPhoto': 'No receipt photo', 'zoom': 'Tap to zoom',
    'edit': 'Edit', 'delete': 'Delete expense', 'deleteQ': 'Delete this expense?', 'cancel': 'Cancel', 'ok': 'OK',
    'myBudget': 'My budget', 'monthly': 'Monthly budget', 'currency': 'Currency', 'warnAt': 'Warn me at',
    'warnEx': 'You will be warned at', 'notifs': 'Notifications', 'startDay': 'Month starts on day', 'catBudget': 'Budget per category',
    'saveBudget': 'Save budget', 'setBudgetFirst': 'Set your monthly budget', 'settings': 'Settings', 'categories': 'Categories',
    'newCat': 'New category', 'catName': 'Name', 'addCat': 'Add category', 'deleteCatQ': 'Delete this category? Its expenses go to "Other".',
    'photos': 'Receipt photos', 'keepPhotos': 'Keep photos', 'always': 'Always', 'never': 'Never', 'months': '{n} months',
    'space': 'Space used', 'backup': 'Backup to a file', 'restore': 'Restore a backup', 'restoreQ': 'Replace ALL the data of this phone with the backup?',
    'restored': 'Backup restored', 'badBackup': 'This file is not a BudgetControle backup', 'language': 'Language', 'phoneLang': 'Phone language',
    'where': 'Everything is stored only on this phone', 'premium': 'Premium', 'pSub': 'Take full control of your money',
    'f1': 'A budget for each category', 'f2': 'Monthly charts and comparisons', 'f3': 'Cloud backup + all your phones',
    'f4': 'Export to Excel and PDF', 'f5': 'Shared family budget', 'f6': 'Better reading of difficult receipts',
    'pm': 'Monthly', 'py': 'Yearly', 'trial': 'Start 7 days free', 'freeKeep': 'The free version stays free, forever',
    'soon': 'Coming soon', 'nTitleNear': 'Close to your budget', 'nTextNear': 'You have used {p}% of your {m} budget.',
    'nTitleOver': 'Budget exceeded', 'nTextOver': 'You are {a} over your {m} budget.', 'today': 'Today', 'yesterday': 'Yesterday',
    'readError': 'The receipt could not be read: type the amount',
    'seeRead': 'What the phone read', 'copyText': 'Copy the text', 'copied': 'Copied', 'nothingRead': 'No text found on the photo',
    'c_food': 'Groceries', 'c_trans': 'Transport', 'c_home': 'Home', 'c_fun': 'Leisure', 'c_health': 'Health',
    'c_shop': 'Shopping', 'c_bills': 'Bills', 'c_other': 'Other',
  },
  'es': {
    'app': 'BudgetControle', 'hello': 'Hola', 'spent': 'Gastado este mes', 'of': 'de', 'left': 'Quedan',
    'daysLeft': 'faltan {n} días', 'near': 'Has usado el {p}% de tu presupuesto', 'exceeded': 'Has superado tu presupuesto mensual',
    'overBy': 'Superado en', 'byCat': 'Por categoría', 'recent': 'Recientes', 'noExpenses': 'Aún no hay gastos este mes.\n¡Escanea tu primer ticket!',
    'scan': 'Escanear ticket', 'camera': 'Hacer una foto', 'gallery': 'Desde la galería', 'manual': 'Añadir sin ticket',
    'reading': 'Leyendo el ticket…', 'newExpense': 'Nuevo gasto', 'totalFound': 'Total encontrado en el ticket',
    'totalCheck': 'Revisa el importe', 'noTotal': 'No se encontró el total: escribe el importe', 'amount': 'Importe',
    'tapFix': 'Toca para corregir', 'store': 'Tienda', 'date': 'Fecha', 'note': 'Nota', 'chooseCat': 'Elige una categoría',
    'save': 'Guardar gasto', 'saved': 'Gasto guardado', 'needCat': 'Elige una categoría', 'needAmount': 'Escribe el importe',
    'expense': 'Gasto', 'receipt': 'Foto del ticket', 'noPhoto': 'Sin foto del ticket', 'zoom': 'Toca para ampliar',
    'edit': 'Editar', 'delete': 'Borrar gasto', 'deleteQ': '¿Borrar este gasto?', 'cancel': 'Cancelar', 'ok': 'OK',
    'myBudget': 'Mi presupuesto', 'monthly': 'Presupuesto mensual', 'currency': 'Moneda', 'warnAt': 'Avísame al',
    'warnEx': 'Te avisaremos al llegar a', 'notifs': 'Notificaciones', 'startDay': 'El mes empieza el día', 'catBudget': 'Presupuesto por categoría',
    'saveBudget': 'Guardar presupuesto', 'setBudgetFirst': 'Define tu presupuesto mensual', 'settings': 'Ajustes', 'categories': 'Categorías',
    'newCat': 'Nueva categoría', 'catName': 'Nombre', 'addCat': 'Añadir categoría', 'deleteCatQ': '¿Borrar esta categoría? Sus gastos pasan a "Otros".',
    'photos': 'Fotos de tickets', 'keepPhotos': 'Guardar fotos', 'always': 'Siempre', 'never': 'Nunca', 'months': '{n} meses',
    'space': 'Espacio usado', 'backup': 'Copia en un archivo', 'restore': 'Restaurar una copia', 'restoreQ': '¿Reemplazar TODOS los datos de este móvil por la copia?',
    'restored': 'Copia restaurada', 'badBackup': 'Este archivo no es una copia de BudgetControle', 'language': 'Idioma', 'phoneLang': 'Idioma del móvil',
    'where': 'Todo se guarda solo en este móvil', 'premium': 'Premium', 'pSub': 'Controla tu dinero al 100%',
    'f1': 'Un presupuesto por categoría', 'f2': 'Gráficos y comparaciones mensuales', 'f3': 'Copia en la nube + todos tus móviles',
    'f4': 'Exportar a Excel y PDF', 'f5': 'Presupuesto familiar compartido', 'f6': 'Mejor lectura de tickets difíciles',
    'pm': 'Mensual', 'py': 'Anual', 'trial': 'Empieza 7 días gratis', 'freeKeep': 'La versión gratuita sigue gratis, siempre',
    'soon': 'Próximamente', 'nTitleNear': 'Cerca de tu presupuesto', 'nTextNear': 'Has usado el {p}% de tu presupuesto de {m}.',
    'nTitleOver': 'Presupuesto superado', 'nTextOver': 'Has superado en {a} tu presupuesto de {m}.', 'today': 'Hoy', 'yesterday': 'Ayer',
    'readError': 'No se pudo leer el ticket: escribe el importe',
    'seeRead': 'Lo que leyó el móvil', 'copyText': 'Copiar el texto', 'copied': 'Copiado', 'nothingRead': 'No se encontró texto en la foto',
    'c_food': 'Supermercado', 'c_trans': 'Transporte', 'c_home': 'Hogar', 'c_fun': 'Ocio', 'c_health': 'Salud',
    'c_shop': 'Compras', 'c_bills': 'Facturas', 'c_other': 'Otros',
  },
  'fr': {
    'app': 'BudgetControle', 'hello': 'Bonjour', 'spent': 'Dépensé ce mois-ci', 'of': 'sur', 'left': 'Reste',
    'daysLeft': 'encore {n} jours', 'near': 'Vous avez utilisé {p} % de votre budget', 'exceeded': 'Vous avez dépassé votre budget mensuel',
    'overBy': 'Dépassé de', 'byCat': 'Par catégorie', 'recent': 'Récents', 'noExpenses': 'Aucune dépense ce mois-ci.\nScannez votre premier ticket !',
    'scan': 'Scanner un ticket', 'camera': 'Prendre une photo', 'gallery': 'Depuis la galerie', 'manual': 'Ajouter sans ticket',
    'reading': 'Lecture du ticket…', 'newExpense': 'Nouvelle dépense', 'totalFound': 'Total trouvé sur le ticket',
    'totalCheck': 'Vérifiez le montant', 'noTotal': 'Total introuvable : tapez le montant', 'amount': 'Montant',
    'tapFix': 'Appuyez pour corriger', 'store': 'Magasin', 'date': 'Date', 'note': 'Note', 'chooseCat': 'Choisissez une catégorie',
    'save': 'Enregistrer', 'saved': 'Dépense enregistrée', 'needCat': 'Choisissez une catégorie', 'needAmount': 'Tapez le montant',
    'expense': 'Dépense', 'receipt': 'Photo du ticket', 'noPhoto': 'Pas de photo du ticket', 'zoom': 'Appuyez pour agrandir',
    'edit': 'Modifier', 'delete': 'Supprimer la dépense', 'deleteQ': 'Supprimer cette dépense ?', 'cancel': 'Annuler', 'ok': 'OK',
    'myBudget': 'Mon budget', 'monthly': 'Budget mensuel', 'currency': 'Devise', 'warnAt': 'M\'alerter à',
    'warnEx': 'Vous serez alerté à', 'notifs': 'Notifications', 'startDay': 'Le mois commence le', 'catBudget': 'Budget par catégorie',
    'saveBudget': 'Enregistrer le budget', 'setBudgetFirst': 'Définissez votre budget mensuel', 'settings': 'Réglages', 'categories': 'Catégories',
    'newCat': 'Nouvelle catégorie', 'catName': 'Nom', 'addCat': 'Ajouter la catégorie', 'deleteCatQ': 'Supprimer cette catégorie ? Ses dépenses passent dans « Autres ».',
    'photos': 'Photos des tickets', 'keepPhotos': 'Garder les photos', 'always': 'Toujours', 'never': 'Jamais', 'months': '{n} mois',
    'space': 'Espace utilisé', 'backup': 'Sauvegarde dans un fichier', 'restore': 'Restaurer une sauvegarde', 'restoreQ': 'Remplacer TOUTES les données de ce téléphone par la sauvegarde ?',
    'restored': 'Sauvegarde restaurée', 'badBackup': 'Ce fichier n\'est pas une sauvegarde BudgetControle', 'language': 'Langue', 'phoneLang': 'Langue du téléphone',
    'where': 'Tout est enregistré uniquement sur ce téléphone', 'premium': 'Premium', 'pSub': 'Maîtrisez totalement votre argent',
    'f1': 'Un budget pour chaque catégorie', 'f2': 'Graphiques et comparaisons mensuels', 'f3': 'Sauvegarde cloud + tous vos téléphones',
    'f4': 'Export Excel et PDF', 'f5': 'Budget familial partagé', 'f6': 'Meilleure lecture des tickets difficiles',
    'pm': 'Mensuel', 'py': 'Annuel', 'trial': 'Essai gratuit de 7 jours', 'freeKeep': 'La version gratuite reste gratuite, pour toujours',
    'soon': 'Bientôt disponible', 'nTitleNear': 'Proche de votre budget', 'nTextNear': 'Vous avez utilisé {p} % de votre budget de {m}.',
    'nTitleOver': 'Budget dépassé', 'nTextOver': 'Vous avez dépassé votre budget de {m} de {a}.', 'today': 'Aujourd\'hui', 'yesterday': 'Hier',
    'readError': 'Le ticket n\'a pas pu être lu : tapez le montant',
    'seeRead': 'Ce que le téléphone a lu', 'copyText': 'Copier le texte', 'copied': 'Copié', 'nothingRead': 'Aucun texte trouvé sur la photo',
    'c_food': 'Courses', 'c_trans': 'Transport', 'c_home': 'Maison', 'c_fun': 'Loisirs', 'c_health': 'Santé',
    'c_shop': 'Shopping', 'c_bills': 'Factures', 'c_other': 'Autres',
  },
};

const List<String> languages = ['en', 'es', 'fr'];
const Map<String, String> languageNames = {'en': 'English', 'es': 'Español', 'fr': 'Français'};
const Map<String, String> localeOf = {'en': 'en_GB', 'es': 'es_ES', 'fr': 'fr_FR'};

String lang = 'en'; // set by AppState from the settings / the phone

/// the text of [key] in the current language; {x} placeholders replaced from [args]
String tr(String key, [Map<String, Object> args = const {}]) {
  var s = _t[lang]?[key] ?? _t['en']![key] ?? key;
  args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}
