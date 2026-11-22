import 'package:flutter/material.dart';

import 'api.dart';

const ink = Color(0xFF17253D);
const brand = Color(0xFF314784);
const canvas = Color(0xFFF5F7FB);
const muted = Color(0xFF68758B);
const line = Color(0xFFE5EAF2);

class AppState extends ChangeNotifier {
  AdminApi api;
  Json? user;
  bool loading = true;
  bool arabic = false;
  String? sessionNotice;
  AppState({AdminApi? api}) : api = api ?? BackendApi() {
    _bind();
  }
  bool get isAdmin => user?['role'] == 'ADMIN';
  String tr(String value) => arabic ? (translations[value] ?? value) : value;
  String name(Json record) =>
      (record[arabic ? 'nameAr' : 'nameEn'] ?? record['nameEn'] ?? '')
          .toString();
  void toggleLanguage() {
    arabic = !arabic;
    notifyListeners();
  }

  void _bind() {
    if (api is BackendApi) {
      (api as BackendApi).onUnauthorized = () {
        if (user != null) {
          user = null;
          sessionNotice = 'Your session expired. Please sign in again.';
          notifyListeners();
        }
      };
    }
  }

  Future<void> restore() async {
    try {
      user = Map<String, dynamic>.from(
        await api.request('GET', 'auth/me') as Map,
      );
    } on ApiException catch (e) {
      if (e.status != 401) sessionNotice = e.message;
    } catch (_) {
      sessionNotice = 'Unable to restore your session.';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> login(String username, String password) async {
    await api.request(
      'POST',
      'auth/login',
      data: {'username': username, 'password': password},
    );
    user = Map<String, dynamic>.from(
      await api.request('GET', 'auth/me') as Map,
    );
    sessionNotice = null;
    notifyListeners();
  }

  void preview() {
    api.close();
    api = PreviewApi();
    user = {'username': 'Preview administrator', 'role': 'ADMIN'};
    sessionNotice = null;
    notifyListeners();
  }

  void passwordChanged() {
    user = null;
    sessionNotice = 'Password changed. Sign in again.';
    notifyListeners();
  }

  Future<void> logout() async {
    await api.request('POST', 'auth/logout');
    api.close();
    api = BackendApi();
    _bind();
    user = null;
    sessionNotice = null;
    notifyListeners();
  }

  @override
  void dispose() {
    api.close();
    super.dispose();
  }
}

const translations = <String, String>{
  'The admin service is unavailable. Please try again later.':
      'خدمة الإدارة غير متاحة. يرجى المحاولة لاحقاً.',
  'The server returned an unexpected response.':
      'أعاد الخادم استجابة غير متوقعة.',
  'Cannot connect to the admin server. Check your connection and API configuration.':
      'تعذر الاتصال بخادم الإدارة. تحقق من الاتصال وإعدادات الخدمة.',
  'The request timed out. Please try again.':
      'انتهت مهلة الطلب. يرجى المحاولة مجدداً.',
  'The upload timed out. Please try again.':
      'انتهت مهلة رفع الصورة. يرجى المحاولة مجدداً.',
  'Image upload failed. Check your connection.':
      'فشل رفع الصورة. تحقق من الاتصال.',
  'Something went wrong. Please try again.': 'حدث خطأ. يرجى المحاولة مجدداً.',
  'Dependent records': 'السجلات المرتبطة',
  'Referenced posts': 'المنشورات المرتبطة',
  'Row': 'صف',
  'Add row': 'إضافة صف',
  'Remove row': 'إزالة الصف',
  'entries': 'إدخال',
  'Saved rows': 'الصفوف المحفوظة',
  'Only remaining rows will be submitted.': 'سيتم إرسال الصفوف المتبقية فقط.',
  'Duplicate entry in this add.': 'إدخال مكرر في هذه الإضافة.',
  'Moto Part': 'موتو بارت',
  'ADMIN WORKSPACE': 'مساحة الإدارة',
  'Marketplace operations': 'إدارة السوق',
  'Dashboard': 'لوحة التحكم',
  'Catalog': 'الكتالوج',
  'Advertisements': 'الإعلانات',
  'Posts': 'المنشورات',
  'Settings': 'الإعدادات',
  'Overview': 'نظرة عامة',
  'Manage your marketplace, all in one place.': 'أدر السوق من مكان واحد.',
  'Catalog management': 'إدارة الكتالوج',
  'Build a consistent catalog in English and Arabic.':
      'أنشئ كتالوجاً منظماً بالإنجليزية والعربية.',
  'Currency code': 'رمز العملة',
  'Enter a three-letter currency code.':
      'أدخل رمز العملة المكون من ثلاثة أحرف.',
  'Cities': 'المدن',
  'Vehicle types': 'أنواع المركبات',
  'Makes': 'الشركات المصنعة',
  'Models': 'الطرازات',
  'Years': 'السنوات',
  'Series': 'الفئات',
  'Parts': 'القطع',
  'Subparts': 'القطع الفرعية',
  'Advertisement management': 'إدارة الإعلانات',
  'Manage the banners your community sees.':
      'أدر الإعلانات التي يشاهدها المستخدمون.',
  'Post moderation': 'مراجعة المنشورات',
  'Review listings and keep the marketplace trusted.':
      'راجع المنشورات وحافظ على موثوقية السوق.',
  'Marketplace settings': 'إعدادات السوق',
  'Control how new posts reach your community.':
      'تحكم في نشر المنشورات الجديدة.',
  'Sign out': 'تسجيل الخروج',
  'Sign in': 'تسجيل الدخول',
  'Username': 'اسم المستخدم',
  'Password': 'كلمة المرور',
  'Welcome back': 'مرحباً بعودتك',
  'Sign in to your admin workspace.': 'سجّل الدخول إلى مساحة الإدارة.',
  'Open local preview': 'فتح المعاينة المحلية',
  'Preview uses sample data. Changes reset when you reload.':
      'تستخدم المعاينة بيانات تجريبية. تُمسح التغييرات عند إعادة التحميل.',
  'LOCAL PREVIEW': 'معاينة محلية',
  'You are viewing sample data. Changes are not saved to the server.':
      'تعرض بيانات تجريبية. لا تُحفظ التغييرات في الخادم.',
  'Administrator': 'مدير النظام',
  'Moderator': 'مشرف',
  'Workspace': 'مساحة العمل',
  'Management': 'الإدارة',
  'Total posts': 'إجمالي المنشورات',
  'Awaiting review': 'بانتظار المراجعة',
  'Approved posts': 'المنشورات المفعّلة',
  'Active advertisements': 'الإعلانات النشطة',
  'Recent posts': 'أحدث المنشورات',
  'Latest submissions from your community': 'أحدث منشورات المستخدمين',
  'View all posts': 'عرض كل المنشورات',
  'Catalog at a glance': 'لمحة عن الكتالوج',
  'Structured for every vehicle.': 'منظّم لكل مركبة.',
  'Manage catalog': 'إدارة الكتالوج',
  'Recent activity': 'النشاط الأخير',
  'Changes made in this workspace': 'التغييرات في مساحة العمل',
  'No activity yet': 'لا يوجد نشاط بعد',
  'Actions will appear here after your first change.':
      'ستظهر الإجراءات هنا بعد أول تغيير.',
  'Search': 'بحث',
  'Search records…': 'ابحث في السجلات…',
  'Search posts…': 'ابحث في المنشورات…',
  'Search advertisements…': 'ابحث في الإعلانات…',
  'All statuses': 'كل الحالات',
  'All types': 'كل الأنواع',
  'All cities': 'كل المدن',
  'All vehicle types': 'كل أنواع المركبات',
  'VERIFIED': 'موثّق',
  'Archived': 'مؤرشف',
  'Archive': 'أرشفة',
  'Archive this post?': 'أرشفة هذا الإعلان؟',
  'This post will be archived for 3 months, then permanently deleted.':
      'سيتم حفظ الإعلان في الأرشيف لمدة 3 أشهر، ثم حذفه نهائياً.',
  'PENDING': 'بانتظار المراجعة',
  'APPROVED': 'معتمد',
  'SUSPENDED': 'موقوف',
  'DELETED': 'محذوف',
  'BUY': 'شراء',
  'SELL': 'بيع',
  'Active': 'نشط',
  'Inactive': 'غير نشط',
  'Name': 'الاسم',
  'English name': 'الاسم بالإنجليزية',
  'Arabic name': 'الاسم بالعربية',
  'Status': 'الحالة',
  'Order': 'الترتيب',
  'Actions': 'الإجراءات',
  'Edit': 'تعديل',
  'Deactivate': 'تعطيل',
  'Activate': 'تفعيل',
  'Delete': 'حذف',
  'Add record': 'إضافة سجل',
  'Edit record': 'تعديل السجل',
  'New advertisement': 'إعلان جديد',
  'Edit advertisement': 'تعديل الإعلان',
  'Save changes': 'حفظ التغييرات',
  'Create': 'إنشاء',
  'Cancel': 'إلغاء',
  'Close': 'إغلاق',
  'Refresh': 'تحديث',
  'Retry': 'إعادة المحاولة',
  'No records found': 'لا توجد سجلات',
  'Try another search or add your first record.':
      'جرّب بحثاً آخر أو أضف أول سجل.',
  'No posts found': 'لا توجد منشورات',
  'Try adjusting your filters.': 'جرّب تعديل عوامل التصفية.',
  'No advertisements yet': 'لا توجد إعلانات بعد',
  'Create a banner for your marketplace.': 'أنشئ إعلاناً للسوق.',
  'Previous': 'السابق',
  'Next': 'التالي',
  'Page': 'صفحة',
  'of': 'من',
  'records': 'سجل',
  'Title': 'العنوان',
  'Seller': 'البائع',
  'City': 'المدينة',
  'Price': 'السعر',
  'View details': 'عرض التفاصيل',
  'Enable': 'تفعيل',
  'Disable': 'تعطيل',
  'Description': 'الوصف',
  'Vehicle details': 'تفاصيل المركبة',
  'Make': 'الشركة المصنعة',
  'Model': 'الطراز',
  'Year': 'السنة',
  'Part': 'القطعة',
  'Subpart': 'القطعة الفرعية',
  'Vehicle type': 'نوع المركبة',
  'Published': 'تاريخ الإنشاء',
  'No images attached': 'لا توجد صور مرفقة',
  'Moderation': 'المراجعة',
  'Reason': 'السبب',
  'Explain this moderation decision': 'اشرح سبب قرار المراجعة',
  'Confirm': 'تأكيد',
  'Delete this post?': 'حذف هذا المنشور؟',
  'This post will be removed from public view.':
      'سيُزال هذا المنشور من العرض العام.',
  'Deactivate this record?': 'تعطيل هذا السجل؟',
  'Existing posts keep their references. Dependent records are checked by the server.':
      'تحتفظ المنشورات بمراجعها. يتحقق الخادم من السجلات المرتبطة.',
  'Delete this advertisement?': 'حذف هذا الإعلان؟',
  'The banner will no longer appear in the app.': 'لن يظهر الإعلان في التطبيق.',
  'Image': 'الصورة',
  'Choose image': 'اختيار صورة',
  'Replace image': 'استبدال الصورة',
  'Click URL': 'رابط النقر',
  'Optional English text': 'نص اختياري بالإنجليزية',
  'Optional Arabic text': 'نص اختياري بالعربية',
  'Display order': 'ترتيب العرض',
  'Image or icon URL': 'رابط الصورة أو الأيقونة',
  'Optional': 'اختياري',
  'Required': 'مطلوب',
  'Choose': 'اختر',
  'None': 'بدون',
  'Please complete this field.': 'يرجى إكمال هذا الحقل.',
  'Enter a valid HTTP or HTTPS URL.': 'أدخل رابط HTTP أو HTTPS صالحاً.',
  'Enter a nonnegative whole number.': 'أدخل عدداً صحيحاً غير سالب.',
  'Enter a year between 1900 and 2100.': 'أدخل سنة بين 1900 و2100.',
  'Use a JPEG, PNG or WebP image up to 10 MB.':
      'استخدم صورة JPEG أو PNG أو WebP بحجم أقصى 10 ميغابايت.',
  'Automatic approval': 'الموافقة التلقائية',
  'Automatically enable new posts': 'تفعيل المنشورات الجديدة تلقائياً',
  'When off, new posts wait for an administrator to review them.':
      'عند الإيقاف، تنتظر المنشورات مراجعة المدير.',
  'Applies to future submissions only. Existing posts are unchanged.':
      'ينطبق على المنشورات القادمة فقط. لا يغيّر المنشورات الحالية.',
  'Account security': 'أمان الحساب',
  'Change password': 'تغيير كلمة المرور',
  'Current password': 'كلمة المرور الحالية',
  'New password': 'كلمة المرور الجديدة',
  'Confirm password': 'تأكيد كلمة المرور',
  'Use at least 12 characters.': 'استخدم 12 حرفاً على الأقل.',
  'Passwords do not match.': 'كلمتا المرور غير متطابقتين.',
  'Saved successfully.': 'تم الحفظ بنجاح.',
  'Updated successfully.': 'تم التحديث بنجاح.',
  'Password changed. Sign in again.':
      'تم تغيير كلمة المرور. سجّل الدخول مجدداً.',
  'Preview cannot change a real password.':
      'لا يمكن للمعاينة تغيير كلمة مرور حقيقية.',
  'Your session expired. Please sign in again.':
      'انتهت جلستك. يرجى تسجيل الدخول مجدداً.',
  'Unable to load data': 'تعذر تحميل البيانات',
  'From date': 'من تاريخ',
  'To date': 'إلى تاريخ',
  'Clear filters': 'مسح التصفية',
  'Catalog records': 'سجلات الكتالوج',
  'Review pending posts': 'مراجعة المنشورات المعلقة',
  'Needs your attention': 'بحاجة إلى انتباهك',
  'Keep your catalog connected': 'حافظ على ترابط الكتالوج',
  'Vehicle type → Make → Model → Year → Series → Part → Subpart':
      'نوع المركبة ← الشركة ← الطراز ← السنة ← الفئة ← القطعة ← القطعة الفرعية',
  'Bilingual catalog': 'كتالوج ثنائي اللغة',
  'English & Arabic': 'الإنجليزية والعربية',
  'Marketplace admin': 'إدارة السوق',
  'Manage the details.\nMove the marketplace.': 'أدر التفاصيل.\nوطوّر السوق.',
  'Your vehicles, parts and community. One workspace to keep everything running.':
      'المركبات والقطع والمستخدمون. مساحة واحدة لإدارة كل شيء.',
  'Secure backend sign in': 'تسجيل دخول آمن عبر الخادم',
  'No public administrator registration.': 'لا يتوفر تسجيل عام للمديرين.',
  'Version conflict. Refresh before saving again.':
      'تعارض في الإصدار. حدّث قبل الحفظ مجدداً.',
  'Image required.': 'الصورة مطلوبة.',
  'Updated': 'آخر تحديث',
  'Select the parent records first.': 'اختر السجلات الأصلية أولاً.',
};
