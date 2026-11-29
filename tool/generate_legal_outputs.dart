import 'dart:io';
import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/constants/legal_privacy_sections.dart';
import 'package:safeshield/core/constants/legal_specialized_sections.dart';
import 'package:safeshield/core/constants/legal_terms_sections.dart';

void main() {
  // 1. Regenerate docs/PRIVACY_POLICY.md & docs/TERMS_AND_CONDITIONS.md from single Dart source
  File('docs/PRIVACY_POLICY.md').writeAsStringSync(
    _toMarkdown(
      title: '${LegalConfig.appName} Privacy Policy',
      version: LegalPrivacySections.version,
      sections: LegalPrivacySections.sections,
    ),
  );
  File('docs/TERMS_AND_CONDITIONS.md').writeAsStringSync(
    _toMarkdown(
      title: '${LegalConfig.appName} Terms and Conditions',
      version: LegalTermsSections.version,
      sections: LegalTermsSections.sections,
    ),
  );

  // 2. Generate ready-to-deploy static HTML legal pages under docs/website_legal/
  final outDir = Directory('docs/website_legal')..createSync(recursive: true);

  final allPages = <({
    String fileName,
    String slug,
    String title,
    String version,
    List<LegalSection> sections,
  })>[
    (
      fileName: 'privacy-policy.html',
      slug: LegalConfig.pathPrivacy,
      title: 'Privacy Policy',
      version: LegalPrivacySections.version,
      sections: LegalPrivacySections.sections,
    ),
    (
      fileName: 'terms-and-conditions.html',
      slug: LegalConfig.pathTerms,
      title: 'Terms and Conditions',
      version: LegalTermsSections.version,
      sections: LegalTermsSections.sections,
    ),
    for (final doc in LegalSpecializedDocs.allSpecialized)
      (
        fileName: '${doc.webPath.substring(1)}.html',
        slug: doc.webPath,
        title: doc.title,
        version: doc.version,
        sections: doc.sections,
      ),
  ];

  // Hub index page (/legal -> legal.html)
  File('${outDir.path}/legal.html').writeAsStringSync(
    _renderHubHtml(allPages),
  );

  // Individual legal pages
  for (final page in allPages) {
    File('${outDir.path}/${page.fileName}').writeAsStringSync(
      _renderDocHtml(
        title: page.title,
        version: page.version,
        sections: page.sections,
        allPages: allPages,
      ),
    );
  }

  // Licenses page (/licenses -> licenses.html)
  File('${outDir.path}/licenses.html').writeAsStringSync(
    _renderLicensesHtml(allPages),
  );

  stdout.writeln('Generated ${allPages.length + 2} HTML legal pages and synced Markdown policies.');
}

String _toMarkdown({
  required String title,
  required String version,
  required List<LegalSection> sections,
}) {
  final b = StringBuffer()
    ..writeln('# $title (v$version)')
    ..writeln()
    ..writeln('**Effective Date:** ${LegalConfig.effectiveDate}  ')
    ..writeln('**Last Updated:** ${LegalConfig.lastUpdatedDate}  ')
    ..writeln('**Document Version:** $version')
    ..writeln()
    ..writeln('> **Draft Notice:** Replace `[...]` placeholders with verified developer/company details and have qualified counsel review prior to publication.')
    ..writeln();
  for (final s in sections) {
    b.writeln('## ${s.title}');
    for (final p in s.paragraphs) {
      b.writeln(p);
      b.writeln();
    }
  }
  return b.toString();
}

String _esc(String input) => input
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

const String _sharedCss = '''
:root {
  --bg: #F8FAFC;
  --surface: #FFFFFF;
  --text: #0B1220;
  --muted: #64748B;
  --accent: #2563EB;
  --ok: #10B981;
  --border: #E2E8F0;
}
* { box-sizing: border-box; }
body {
  margin: 0;
  font-family: Inter, -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
  background: var(--bg);
  color: var(--text);
  line-height: 1.65;
}
header {
  background: #0B1220;
  color: #F8FAFC;
  padding: 20px 24px;
}
header .inner, main, footer .inner {
  max-width: 920px;
  margin: 0 auto;
}
header a { color: #93C5FD; text-decoration: none; font-weight: 600; }
main { padding: 32px 24px 56px; }
.meta {
  display: inline-block;
  background: #D1FAE5;
  color: #064E3B;
  padding: 4px 12px;
  border-radius: 999px;
  font-size: 0.85rem;
  font-weight: 600;
  margin-bottom: 16px;
}
.toc, .card {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 14px;
  padding: 20px 24px;
  margin-bottom: 18px;
}
.toc ul { margin: 8px 0 0; padding-left: 20px; columns: 2; gap: 24px; }
.toc a { color: var(--accent); text-decoration: none; }
h1 { margin: 0 0 10px; font-size: 2rem; letter-spacing: -0.02em; }
h2 { margin: 0 0 12px; font-size: 1.2rem; color: var(--accent); }
p { margin: 0 0 10px; white-space: pre-line; }
footer {
  border-top: 1px solid var(--border);
  background: var(--surface);
  padding: 24px;
  font-size: 0.9rem;
  color: var(--muted);
}
footer nav { display: flex; flex-wrap: wrap; gap: 10px 18px; margin-bottom: 12px; }
footer a { color: var(--accent); text-decoration: none; }
@media (max-width: 680px) { .toc ul { columns: 1; } }
@media print {
  header, footer, .toc { background: #fff; color: #000; border-color: #ccc; }
  .card { break-inside: avoid; border: 1px solid #ddd; }
}
''';

String _renderFooter(
  List<({String fileName, String slug, String title, String version, List<LegalSection> sections})> allPages,
) {
  final links = [
    '<a href="legal.html">Legal Hub</a>',
    ...allPages.map((p) => '<a href="${p.fileName}">${_esc(p.title)}</a>'),
    '<a href="licenses.html">Open-Source Licenses</a>',
  ].join('\n');
  return '''
<footer>
  <div class="inner">
    <nav aria-label="Legal documents">
      $links
    </nav>
    <p>Contact: ${_esc(LegalConfig.supportEmail)} | Privacy: ${_esc(LegalConfig.privacyEmail)} | Grievance: ${_esc(LegalConfig.grievanceEmail)}</p>
    <p>${_esc(LegalConfig.appName)} (${_esc(LegalConfig.applicationId)}) — ${_esc(LegalConfig.legalEntityName)}</p>
  </div>
</footer>''';
}

String _renderDocHtml({
  required String title,
  required String version,
  required List<LegalSection> sections,
  required List<({String fileName, String slug, String title, String version, List<LegalSection> sections})> allPages,
}) {
  final toc = sections
      .map((s) => '<li><a href="#${_esc(s.id)}">${_esc(s.title)}</a></li>')
      .join('\n');
  final cards = sections.map((s) {
    final paras = s.paragraphs.map((p) => '<p>${_esc(p)}</p>').join('\n');
    return '<section class="card" id="${_esc(s.id)}">\n<h2>${_esc(s.title)}</h2>\n$paras\n</section>';
  }).join('\n');

  return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${_esc(LegalConfig.appName)} — ${_esc(title)}</title>
  <style>$_sharedCss</style>
</head>
<body>
  <header>
    <div class="inner">
      <a href="legal.html">${_esc(LegalConfig.appName)} Legal Center</a>
    </div>
  </header>
  <main>
    <span class="meta">Version ${_esc(version)} • Effective ${_esc(LegalConfig.effectiveDate)} • Updated ${_esc(LegalConfig.lastUpdatedDate)}</span>
    <h1>${_esc(title)}</h1>
    <nav class="toc" aria-label="Table of contents">
      <strong>Table of Contents</strong>
      <ul>$toc</ul>
    </nav>
    $cards
  </main>
  ${_renderFooter(allPages)}
</body>
</html>
''';
}

String _renderHubHtml(
  List<({String fileName, String slug, String title, String version, List<LegalSection> sections})> allPages,
) {
  final cards = allPages
      .map(
        (p) => '<div class="card"><h2><a href="${p.fileName}">${_esc(p.title)}</a></h2>'
            '<p>Path: <code>${_esc(p.slug)}</code> • Version ${_esc(p.version)} • Effective ${_esc(LegalConfig.effectiveDate)}</p></div>',
      )
      .join('\n');
  return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${_esc(LegalConfig.appName)} — Legal & Privacy Center</title>
  <style>$_sharedCss</style>
</head>
<body>
  <header><div class="inner"><strong>${_esc(LegalConfig.appName)}</strong> — Legal & Compliance Center</div></header>
  <main>
    <span class="meta">Effective ${_esc(LegalConfig.effectiveDate)} • Last Updated ${_esc(LegalConfig.lastUpdatedDate)}</span>
    <h1>Legal & Privacy Documentation</h1>
    $cards
    <div class="card">
      <h2><a href="licenses.html">Open-Source Software Licenses & Attribution</a></h2>
      <p>Path: <code>${_esc(LegalConfig.pathLicenses)}</code></p>
    </div>
  </main>
  ${_renderFooter(allPages)}
</body>
</html>
''';
}

String _renderLicensesHtml(
  List<({String fileName, String slug, String title, String version, List<LegalSection> sections})> allPages,
) {
  return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>${_esc(LegalConfig.appName)} — Open-Source Licenses</title>
  <style>$_sharedCss</style>
</head>
<body>
  <header><div class="inner"><a href="legal.html">${_esc(LegalConfig.appName)} Legal Center</a></div></header>
  <main>
    <span class="meta">Updated ${_esc(LegalConfig.lastUpdatedDate)}</span>
    <h1>Open-Source Software & Blocklist Attributions</h1>
    <div class="card"><h2>StevenBlack Unified Hosts</h2><p>License: MIT License — <a href="https://github.com/StevenBlack/hosts">https://github.com/StevenBlack/hosts</a></p></div>
    <div class="card"><h2>HaGeZi DNS Blocklists</h2><p>License: GNU GPL-3.0 — <a href="https://github.com/hagezi/dns-blocklists">https://github.com/hagezi/dns-blocklists</a></p></div>
    <div class="card"><h2>Flutter & Dart SDK</h2><p>License: BSD-3-Clause — <a href="https://flutter.dev">https://flutter.dev</a></p></div>
    <div class="card"><h2>Riverpod, GoRouter, sqflite, intl</h2><p>License: MIT / BSD-3-Clause — <a href="https://pub.dev">https://pub.dev</a></p></div>
    <div class="card"><h2>AndroidX WorkManager & Biometric</h2><p>License: Apache License 2.0 — <a href="https://developer.android.com/jetpack">https://developer.android.com/jetpack</a></p></div>
  </main>
  ${_renderFooter(allPages)}
</body>
</html>
''';
}
