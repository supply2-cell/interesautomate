' ============================================================
' HELPER: get a row in the table to write into
'
' If the table's last row is completely empty (e.g. the only
' empty row of a freshly cleared table), it is reused.
' Otherwise a new row is appended to the table.
' ============================================================

Private Function GetNewTableRow(ByVal lo As ListObject) As Range

    Dim lastRow As ListRow

    If lo.ListRows.count > 0 Then

        Set lastRow = lo.ListRows(lo.ListRows.count)

        If Application.WorksheetFunction.CountA(lastRow.Range) = 0 Then
            Set GetNewTableRow = lastRow.Range
            Exit Function
        End If

    End If

    Set GetNewTableRow = lo.ListRows.Add(AlwaysInsert:=True).Range

End Function


' ============================================================
' TRANSFER NEW OEMS TO tbl_OEMS (sheet sh_NewProductOems)
' ============================================================

Public Sub TransferProductOemsToNewProductOems()

    Dim loSettings As ListObject
    Dim loOems As ListObject
    Dim loTarget As ListObject

    Dim articleCell As String
    Dim article As String
    Dim oem As String

    Dim idxOems As Long

    Dim row As ListRow
    Dim targetRow As Range

    On Error GoTo ErrHandler

    ' --------------------------------------------------------
    ' Find settings table
    ' --------------------------------------------------------

    Set loSettings = FindTable("tbl_Settings")

    If loSettings Is Nothing Then
        MsgBox "Table tbl_Settings was not found.", vbExclamation, "OEM transfer"
        Exit Sub
    End If

    ' --------------------------------------------------------
    ' Find source OEM table
    ' --------------------------------------------------------

    Set loOems = FindTable("tbl_new_oems")

    If loOems Is Nothing Then
        MsgBox "Table tbl_new_oems was not found.", vbExclamation, "OEM transfer"
        Exit Sub
    End If

    ' --------------------------------------------------------
    ' Find target table on sh_NewProductOems
    ' --------------------------------------------------------

    If sh_NewProductOems.ListObjects.count = 0 Then
        MsgBox "No table was found on sheet " & sh_NewProductOems.Name & ".", _
            vbExclamation, "OEM transfer"
        Exit Sub
    End If

    Set loTarget = sh_NewProductOems.ListObjects(1)   ' tbl_OEMS

    ' --------------------------------------------------------
    ' Get ProductArticleCell from tbl_Settings
    ' --------------------------------------------------------

    articleCell = Trim$(CStr(GetTableValue( _
        loSettings, "ProductArticleCell", "Source", "Value")))

    If Len(articleCell) = 0 Then
        MsgBox "ProductArticleCell was not found in tbl_Settings.", _
            vbExclamation, "OEM transfer"
        Exit Sub
    End If

    ' --------------------------------------------------------
    ' Read article from sh_Process
    ' --------------------------------------------------------

    article = Trim$(CStr(sh_Process.Range(articleCell).value))

    If Len(article) = 0 Then
        MsgBox "Product article is empty.", vbExclamation, "OEM transfer"
        Exit Sub
    End If

    ' --------------------------------------------------------
    ' Find Oems column
    ' --------------------------------------------------------

    idxOems = GetColumnIndex(loOems, "Oems")

    If idxOems = 0 Then
        MsgBox "Column Oems was not found in tbl_new_oems.", _
            vbExclamation, "OEM transfer"
        Exit Sub
    End If

    ' --------------------------------------------------------
    ' Transfer every OEM as a separate table row
    ' --------------------------------------------------------

    For Each row In loOems.ListRows

        oem = Trim$(CStr(row.Range.Cells(1, idxOems).value))

        If Len(oem) > 0 Then

            Set targetRow = GetNewTableRow(loTarget)

            ' Article -> 1st table column
            targetRow.Cells(1, 1).NumberFormat = "@"
            targetRow.Cells(1, 1).value = CStr(article)

            ' OEM -> 2nd table column
            targetRow.Cells(1, 2).NumberFormat = "@"
            targetRow.Cells(1, 2).value = CStr(oem)

        End If

    Next row

    Exit Sub

ErrHandler:

    MsgBox "OEM transfer error:" & vbCrLf & Err.Description, _
        vbExclamation, "OEM transfer"

End Sub


' ============================================================
' TRANSFER CURRENT PRODUCT TO tbl_NewStock (sheet sh_NewProducts)
' ============================================================

Public Sub TransferProductToNewProducts()

    Dim loSettings As ListObject
    Dim loTarget As ListObject
    Dim fields As Variant

    Dim i As Long
    Dim sourceCell As String
    Dim value As Variant

    Dim targetRow As Range
    Dim targetColumn As Long

    On Error GoTo ErrHandler

    ' --------------------------------------------------------
    ' Find settings table
    ' --------------------------------------------------------

    Set loSettings = FindTable("tbl_Settings")

    If loSettings Is Nothing Then
        MsgBox "Table tbl_Settings was not found.", vbExclamation, "Product transfer"
        Exit Sub
    End If

    ' --------------------------------------------------------
    ' Find target table on sh_NewProducts
    ' --------------------------------------------------------

    If sh_NewProducts.ListObjects.count = 0 Then
        MsgBox "No table was found on sheet " & sh_NewProducts.Name & ".", _
            vbExclamation, "Product transfer"
        Exit Sub
    End If

    Set loTarget = sh_NewProducts.ListObjects(1)   ' tbl_NewStock

    ' --------------------------------------------------------
    ' Get export field list
    ' --------------------------------------------------------

    fields = ProductExportFields()

    If (UBound(fields) - LBound(fields) + 1) > loTarget.ListColumns.count Then
        Err.Raise vbObjectError + 1002, "TransferProductToNewProducts", _
            "Table " & loTarget.Name & " has fewer columns than export fields."
    End If

    ' --------------------------------------------------------
    ' Read all values first, so a missing setting does not
    ' leave a half-filled row in the table
    ' --------------------------------------------------------

    Dim values() As Variant
    ReDim values(LBound(fields) To UBound(fields))

    For i = LBound(fields) To UBound(fields)

        sourceCell = Trim$(CStr(GetTableValue( _
            loSettings, CStr(fields(i)), "Source", "Value")))

        If Len(sourceCell) = 0 Then
            Err.Raise vbObjectError + 1001, "TransferProductToNewProducts", _
                "Cell address was not found in tbl_Settings for:" & _
                vbCrLf & CStr(fields(i))
        End If

        values(i) = sh_Process.Range(sourceCell).value

    Next i

    ' --------------------------------------------------------
    ' Write to a table row
    ' First field -> 1st table column, second -> 2nd, etc.
    ' --------------------------------------------------------

    Set targetRow = GetNewTableRow(loTarget)

    For i = LBound(fields) To UBound(fields)

        targetColumn = i - LBound(fields) + 1
        targetRow.Cells(1, targetColumn).value = values(i)

    Next i

    Exit Sub

ErrHandler:

    MsgBox "Product transfer error:" & vbCrLf & Err.Description, _
        vbExclamation, "Product transfer"

End Sub
