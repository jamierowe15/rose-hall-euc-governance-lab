Attribute VB_Name = "TradeExceptions"
Option Explicit

' =====================================================================
'  Daily Trade Exceptions Report  (EUC-001, legacy VBA macro)
'  Reads the day's trades CSV and lists every trade that breaks a rule:
'    MISSING_SETTLEMENT_DATE, SETTLES_BEFORE_TRADE, OVER_LIMIT,
'    NON_POSITIVE_AMOUNT, UNKNOWN_COUNTERPARTY
'  Writes the exceptions to the "Exceptions" sheet and to a CSV file.
'  This is the "before" picture: it is being replaced by
'  src/trade_exceptions.py after a parallel run proves both match.
' =====================================================================

Private Const AMOUNT_LIMIT As Double = 1000000#
Private Const APPROVED As String = "|CDS|DTC|FUNDSERV|EUROCLEAR|"

Public Sub RunTradeExceptions(ByVal inputCsv As String, ByVal outputCsv As String)
    Dim ws As Worksheet
    Dim fIn As Integer, fOut As Integer
    Dim lineText As String, f() As String
    Dim isHeader As Boolean, rowNum As Long
    Dim amount As Double

    Set ws = ThisWorkbook.Worksheets(1)
    ws.Name = "Exceptions"
    ws.Cells.Clear
    ws.Range("A1:B1").Value = Array("trade_id", "exception")
    ws.Range("A1:B1").Font.Bold = True
    rowNum = 1

    fIn = FreeFile
    Open inputCsv For Input As #fIn
    fOut = FreeFile
    Open outputCsv For Output As #fOut
    Print #fOut, "trade_id,exception"

    isHeader = True
    Do While Not EOF(fIn)
        Line Input #fIn, lineText
        If isHeader Then
            isHeader = False
        ElseIf Len(Trim$(lineText)) > 0 Then
            ' trade_id,account,trade_date,settle_date,amount,counterparty
            f = Split(lineText, ",")
            amount = Val(f(4))   ' Val always uses "." as the decimal point

            If Trim$(f(3)) = "" Then
                AddException ws, fOut, rowNum, f(0), "MISSING_SETTLEMENT_DATE"
            ElseIf f(3) < f(2) Then
                AddException ws, fOut, rowNum, f(0), "SETTLES_BEFORE_TRADE"
            End If
            If amount > AMOUNT_LIMIT Then AddException ws, fOut, rowNum, f(0), "OVER_LIMIT"
            If amount <= 0 Then AddException ws, fOut, rowNum, f(0), "NON_POSITIVE_AMOUNT"
            If InStr(1, APPROVED, "|" & UCase$(Trim$(f(5))) & "|") = 0 Then
                AddException ws, fOut, rowNum, f(0), "UNKNOWN_COUNTERPARTY"
            End If
        End If
    Loop

    Close #fIn
    Close #fOut
    ws.Columns("A:B").AutoFit
End Sub

Private Sub AddException(ws As Worksheet, ByVal fOut As Integer, ByRef rowNum As Long, _
                         ByVal tradeId As String, ByVal rule As String)
    rowNum = rowNum + 1
    ws.Cells(rowNum, 1).Value = tradeId
    ws.Cells(rowNum, 2).Value = rule
    Print #fOut, tradeId & "," & rule
End Sub
