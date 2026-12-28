// مرآة موقع غنيمة عند حجب github.io على شبكة المستخدم.
// تقدّم index.html من بناء الويب المنشور إلى فرع gh-pages عبر jsDelivr،
// وبقية الملفات تُحمّل من jsDelivr بفضل base-href في البناء.
const INDEX_URL =
  'https://cdn.jsdelivr.net/gh/aligamal89901-svg/ghanima@gh-pages/index.html';

Deno.serve(async () => {
  const res = await fetch(INDEX_URL, { cache: 'no-store' });
  if (!res.ok) {
    return new Response('الموقع يُنشر الآن، حاول بعد دقيقة', {
      status: 503,
      headers: { 'content-type': 'text/plain; charset=utf-8' },
    });
  }
  const html = await res.text();
  return new Response(html, {
    headers: {
      'content-type': 'text/html; charset=utf-8',
      'cache-control': 'no-store',
    },
  });
});
