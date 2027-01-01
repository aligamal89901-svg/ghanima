{{flutter_js}}
{{flutter_build_config}}

// نحمّل محرك الرسم من موقعنا نفسه بدل www.gstatic.com: الشبكات المحلية كثيراً
// ما تحجب gstatic، وحينها تبقى الصفحة بيضاء بلا أي خطأ.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: "canvaskit/",
  },
});
