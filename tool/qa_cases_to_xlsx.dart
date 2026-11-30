// QA 테스트 케이스 CSV(docs/qa/test_cases.csv)를 서식 있는 엑셀 파일(docs/qa/test_cases.xlsx)로 만든다.
// 사용: fvm dart run tool/qa_cases_to_xlsx.dart   (CSV를 고친 뒤 매번)
//
// 시트 1 "테스트 케이스": 머리글 고정 · 필터 · 줄바꿈 · 우선순위 / 상태 색
// 시트 2 "요약": 우선순위 · 자동화 · 상태 · 모듈별 개수 (COUNTIF 함수 + 계산값)
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

const _csvPath = 'docs/qa/test_cases.csv';
const _xlsxPath = 'docs/qa/test_cases.xlsx';
const _sheet1 = '테스트 케이스';
const _sheet2 = '요약';

/// 자동 테스트로 통과를 확인한 날 (자동화 = 단위 · 위젯)
const _lastRun = '2026-11-30';

// 스타일 번호 (styles.xml의 cellXfs 순서)
const _sHeader = 1,
    _sWrap = 2,
    _sCenter = 3,
    _sP1 = 4,
    _sP2 = 5,
    _sP3 = 6,
    _sPass = 7,
    _sTodo = 8,
    _sTitle = 9,
    _sNum = 10;

void main() {
  final rows = _parseCsv(File(_csvPath).readAsStringSync().replaceFirst('﻿', ''));
  final header = [...rows.first, '상태', '최근 실행일', '결함 ID'];
  final body = [
    for (final r in rows.skip(1))
      () {
        final done = r[11] == '단위' || r[11] == '위젯';
        return [...r, done ? 'Pass' : '미실행', done ? _lastRun : '', ''];
      }(),
  ];

  final archive = Archive();
  void add(String name, String text) {
    final bytes = utf8.encode(text);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }

  add('[Content_Types].xml', _contentTypes);
  add('_rels/.rels', _rootRels);
  add('xl/workbook.xml', _workbook(body.length + 1));
  add('xl/_rels/workbook.xml.rels', _workbookRels);
  add('xl/styles.xml', _styles);
  add('xl/worksheets/sheet1.xml', _casesSheet(header, body));
  add('xl/worksheets/sheet2.xml', _summarySheet(header, body));

  File(_xlsxPath).writeAsBytesSync(ZipEncoder().encode(archive));
  stdout.writeln('$_xlsxPath: 테스트 케이스 ${body.length}개');
}

// ── 시트 1: 테스트 케이스 ─────────────────────────────

const _widths = [13, 12, 16, 40, 9, 12, 12, 22, 24, 36, 42, 11, 34, 12, 9, 12, 10];

/// 짧은 값이라 가운데 정렬할 열: TC ID, 모듈, 우선순위, 유형, 설계 기법, 자동화, 플랫폼, 상태, 실행일, 결함 ID
const _centerCols = {0, 1, 4, 5, 6, 11, 13, 14, 15, 16};

String _casesSheet(List<String> header, List<List<String>> body) {
  final lastCol = _col(header.length - 1);
  final sb = StringBuffer()
    ..write(_sheetHead)
    ..write('<sheetViews><sheetView workbookViewId="0" tabSelected="1">')
    ..write('<pane xSplit="1" ySplit="1" topLeftCell="B2" activePane="bottomRight" state="frozen"/>')
    ..write('</sheetView></sheetViews>')
    ..write('<sheetFormatPr defaultRowHeight="16.5"/><cols>');
  for (var i = 0; i < _widths.length; i++) {
    sb.write('<col min="${i + 1}" max="${i + 1}" width="${_widths[i]}" customWidth="1"/>');
  }
  sb.write('</cols><sheetData>');
  sb.write('<row r="1" ht="24" customHeight="1">');
  for (var c = 0; c < header.length; c++) {
    sb.write(_str('${_col(c)}1', header[c], _sHeader));
  }
  sb.write('</row>');
  for (var i = 0; i < body.length; i++) {
    final r = i + 2;
    sb.write('<row r="$r">');
    for (var c = 0; c < body[i].length; c++) {
      var v = body[i][c];
      // "1) 앱 실행 2) 저장" → 단계마다 줄바꿈
      if (c == 9 || c == 10) v = v.replaceAllMapped(RegExp(r' (?=\d\) )'), (_) => '\n');
      sb.write(_str('${_col(c)}$r', v, _style(c, v)));
    }
    sb.write('</row>');
  }
  sb
    ..write('</sheetData>')
    ..write('<autoFilter ref="A1:$lastCol${body.length + 1}"/>')
    ..write(_validations())
    ..write('<pageMargins left="0.3" right="0.3" top="0.5" bottom="0.5" header="0.3" footer="0.3"/>')
    ..write('<pageSetup orientation="landscape" paperSize="9" fitToWidth="1" fitToHeight="0"/>')
    ..write('</worksheet>');
  return sb.toString();
}

/// 입력 칸 드롭다운: 정해진 값만 고르게 해서 필터 · 요약 개수가 어긋나지 않게 한다. (행 1000까지 = 새 TC 추가 대비)
const _lists = [
  ('B', '모듈', ['시작', '탐색', '기록 입력', '목록', '받아요 · 행사', '행사 사진', '통계', '엑셀', '설정', '로그인 · 계정', '동기화', '업데이트', '데이터']),
  ('E', '우선순위', ['P1', 'P2', 'P3']),
  ('F', '유형', ['기능', 'UI', '예외', '경계값', '데이터 무결성', '호환성', '회귀', '보안 · 데이터 보호']),
  ('G', '설계 기법', ['-', '동등 분할', '경계값 분석', '결정 테이블', '상태 전이']),
  ('L', '자동화', ['단위', '위젯', 'Appium 예정', '수동']),
  ('N', '플랫폼', ['Android/iOS', 'Android', 'iOS', '-']),
  ('O', '상태', ['미실행', 'Pass', 'Fail', 'Blocked']),
];

String _validations() {
  final sb = StringBuffer('<dataValidations count="${_lists.length + 1}">');
  for (final (col, name, values) in _lists) {
    sb.write(
      '<dataValidation type="list" allowBlank="1" showErrorMessage="1" errorTitle="${_esc('$name 입력 오류')}" '
      'error="${_esc('목록에 있는 값만 입력할 수 있습니다: ${values.join(' / ')}')}" sqref="${col}2:${col}1000">'
      '<formula1>${_esc('"${values.join(',')}"')}</formula1></dataValidation>',
    );
  }
  // 최근 실행일: YYYY-MM-DD 글자로
  sb.write(
    '<dataValidation type="custom" allowBlank="1" showInputMessage="1" showErrorMessage="1" '
    'errorTitle="최근 실행일 입력 오류" error="YYYY-MM-DD 형식으로 입력하세요 (예: 2026-11-30)." '
    'promptTitle="최근 실행일" prompt="YYYY-MM-DD 형식" sqref="P2:P1000">'
    '<formula1>${_esc('OR(P2="",AND(LEN(P2)=10,MID(P2,5,1)="-",MID(P2,8,1)="-",ISNUMBER(DATEVALUE(P2))))')}</formula1>'
    '</dataValidation></dataValidations>',
  );
  return sb.toString();
}

int _style(int col, String v) {
  if (col == 4) return {'P1': _sP1, 'P2': _sP2, 'P3': _sP3}[v] ?? _sCenter;
  if (col == 14) return v == 'Pass' ? _sPass : _sTodo;
  return _centerCols.contains(col) ? _sCenter : _sWrap;
}

// ── 시트 2: 요약 ─────────────────────────────────────

String _summarySheet(List<String> header, List<List<String>> body) {
  final sb = StringBuffer()
    ..write(_sheetHead)
    ..write('<sheetViews><sheetView workbookViewId="0"/></sheetViews>')
    ..write(
      '<cols><col min="1" max="1" width="22" customWidth="1"/><col min="2" max="2" width="10" customWidth="1"/></cols>',
    )
    ..write('<sheetData>');
  var r = 1;
  void title(String text) {
    sb.write('<row r="$r" ht="22" customHeight="1">${_str('A$r', text, _sTitle)}</row>');
    r++;
  }

  void group(String label, int col, List<String> values) {
    sb.write('<row r="$r">${_str('A$r', label, _sHeader)}${_str('B$r', '개수', _sHeader)}</row>');
    r++;
    final colLetter = _col(col);
    for (final v in values) {
      final n = body.where((row) => row[col] == v).length;
      final f = "COUNTIF('$_sheet1'!$colLetter:$colLetter,\"$v\")";
      sb.write('<row r="$r">${_str('A$r', v, _sWrap)}<c r="B$r" s="$_sNum"><f>${_esc(f)}</f><v>$n</v></c></row>');
      r++;
    }
    r++; // 빈 줄
  }

  List<String> distinct(int col) => {
    for (final row in body)
      if (row[col].isNotEmpty) row[col],
  }.toList();

  title('마음장부 QA 테스트 케이스 요약');
  sb.write(
    '<row r="$r">${_str('A$r', '전체', _sWrap)}'
    '<c r="B$r" s="$_sNum"><f>${_esc("COUNTA('$_sheet1'!A:A)-1")}</f><v>${body.length}</v></c></row>',
  );
  r += 2;
  group('우선순위', 4, ['P1', 'P2', 'P3']);
  group('자동화', 11, ['단위', '위젯', 'Appium 예정', '수동']);
  group('상태', 14, ['Pass', 'Fail', 'Blocked', '미실행']);
  group('모듈', 1, distinct(1));
  group('유형', 5, distinct(5));
  sb.write('</sheetData></worksheet>');
  return sb.toString();
}

// ── 공통 ─────────────────────────────────────────────

String _str(String ref, String v, int s) => v.isEmpty
    ? '<c r="$ref" s="$s"/>'
    : '<c r="$ref" s="$s" t="inlineStr"><is><t xml:space="preserve">${_esc(v)}</t></is></c>';

String _esc(String v) =>
    v.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

String _col(int i) {
  var n = i + 1, s = '';
  while (n > 0) {
    final m = (n - 1) % 26;
    s = String.fromCharCode(65 + m) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

List<List<String>> _parseCsv(String s) {
  final rows = <List<String>>[];
  var row = <String>[];
  var cell = StringBuffer();
  var quoted = false;
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < s.length && s[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        cell.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      row.add(cell.toString());
      cell = StringBuffer();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < s.length && s[i + 1] == '\n') i++;
      row.add(cell.toString());
      cell = StringBuffer();
      if (row.any((e) => e.isNotEmpty)) rows.add(row);
      row = <String>[];
    } else {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) {
    row.add(cell.toString());
    rows.add(row);
  }
  return rows;
}

const _sheetHead =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">';

const _contentTypes =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
    '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '<Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
    '</Types>';

const _rootRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
    '</Relationships>';

String _workbook(int rows) =>
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
    '<sheets><sheet name="$_sheet1" sheetId="1" r:id="rId1"/><sheet name="$_sheet2" sheetId="2" r:id="rId2"/></sheets>'
    '<definedNames><definedName name="_xlnm._FilterDatabase" localSheetId="0" hidden="1">\'$_sheet1\'!\$A\$1:\$Q\$$rows</definedName></definedNames>'
    '<calcPr calcId="191029" fullCalcOnLoad="1"/>'
    '</workbook>';

const _workbookRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
    '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>'
    '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
    '</Relationships>';

// 색: 머리글 테라코타(앱 대표색), P1 빨강 · P2 노랑 · P3 회색, Pass 초록 · 미실행 회색
String _fill(String rgb) =>
    '<fill><patternFill patternType="solid"><fgColor rgb="FF$rgb"/><bgColor indexed="64"/></patternFill></fill>';
const _border =
    '<border><left style="thin"><color rgb="FFD9D9D9"/></left><right style="thin"><color rgb="FFD9D9D9"/></right>'
    '<top style="thin"><color rgb="FFD9D9D9"/></top><bottom style="thin"><color rgb="FFD9D9D9"/></bottom><diagonal/></border>';
String _xf(int font, int fill, int border, {String h = 'left', bool wrap = true}) =>
    '<xf numFmtId="0" fontId="$font" fillId="$fill" borderId="$border" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">'
    '<alignment horizontal="$h" vertical="${h == 'center' ? 'center' : 'top'}"${wrap ? ' wrapText="1"' : ''}/></xf>';

final _styles =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
    '<fonts count="3">'
    '<font><sz val="10"/><name val="맑은 고딕"/><family val="3"/><charset val="129"/></font>'
    '<font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="맑은 고딕"/><family val="3"/><charset val="129"/></font>'
    '<font><b/><sz val="14"/><name val="맑은 고딕"/><family val="3"/><charset val="129"/></font>'
    '</fonts>'
    '<fills count="7"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>'
    '${_fill('C0714A')}${_fill('FDE2E1')}${_fill('FFF4CC')}${_fill('EEEEEE')}${_fill('DFF5E1')}</fills>'
    '<borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border>$_border</borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="11">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    '${_xf(1, 2, 1, h: 'center')}' // 1 머리글
    '${_xf(0, 0, 1)}' // 2 본문 (줄바꿈)
    '${_xf(0, 0, 1, h: 'center')}' // 3 가운데
    '${_xf(0, 3, 1, h: 'center')}' // 4 P1
    '${_xf(0, 4, 1, h: 'center')}' // 5 P2
    '${_xf(0, 5, 1, h: 'center')}' // 6 P3
    '${_xf(0, 6, 1, h: 'center')}' // 7 Pass
    '${_xf(0, 5, 1, h: 'center')}' // 8 미실행
    '${_xf(2, 0, 0, wrap: false)}' // 9 제목
    '${_xf(0, 0, 1, h: 'center', wrap: false)}' // 10 숫자
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
    '</styleSheet>';
