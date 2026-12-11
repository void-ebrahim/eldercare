// Supabase Auth verifies the email before redirecting to this informational page.
// No tokens, codes, query parameters, or user identifiers are read or stored.
Deno.serve((request: Request) => {
  if (request.method !== 'GET' && request.method !== 'HEAD') {
    return new Response('Method not allowed', {
      status: 405,
      headers: { Allow: 'GET, HEAD' },
    });
  }
  const message = `Elder Care — تأكيد البريد الإلكتروني

تمت العودة من رابط التأكيد. ارجع إلى تطبيق Elder Care واضغط «العودة لتسجيل الدخول»، ثم أدخل بريدك وكلمة المرور.

يمكنك فتح الإيميل على هاتف مختلف عن الجهاز الذي يشغّل التطبيق. لا تحتاج إلى فتح localhost أو تشغيل موقع على الكمبيوتر.

إذا أظهر التطبيق أن البريد لم يتأكد، اطلب رسالة تأكيد جديدة واستخدم أحدث رسالة.

Return to Elder Care and sign in with your email and password. You can open the email on a different device. If the app still reports an unconfirmed email, request a new confirmation message and use the latest link.
`;
  return new Response(request.method === 'HEAD' ? null : message, {
    headers: {
      'Content-Type': 'text/plain; charset=utf-8',
      'Cache-Control': 'no-store',
      'Referrer-Policy': 'no-referrer',
      'X-Content-Type-Options': 'nosniff',
    },
  });
});
