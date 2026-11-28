// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import MyrioramaCore

/// Every interface text, by key. The words are in `Localizable.xcstrings`.
nonisolated enum Strings {
	// Commands
	static let addItem = LocalizedStringResource("command.addItem")
	static let addItemBefore = LocalizedStringResource("command.addItemBefore")
	static let deleteItem = LocalizedStringResource("command.deleteItem")

	/// `Delete Item` or `Delete Items`. Plural variants of the catalog need
	/// the number in the text, and the command name has none.
	static func deleteItems(_ count: Int) -> LocalizedStringResource {
		count == 1 ? deleteItem : LocalizedStringResource("command.deleteItems")
	}

	static let editSelection = LocalizedStringResource("command.editSelection")
	static let showFormulaPane = LocalizedStringResource("command.showFormulaPane")
	static let addCategory = LocalizedStringResource("command.addCategory")
	static let deleteCategory = LocalizedStringResource("command.deleteCategory")
	static let rename = LocalizedStringResource("command.rename")
	static let renameWorksheet = LocalizedStringResource("command.renameWorksheet")
	static let renameView = LocalizedStringResource("command.renameView")
	static let selectItemNames = LocalizedStringResource("command.selectItemNames")
	static let selectCellsOnly = LocalizedStringResource("command.selectCellsOnly")
	static let createMenu = LocalizedStringResource("command.createMenu")
	static let createCategory = LocalizedStringResource("command.createCategory")
	static let createItems = LocalizedStringResource("command.createItems")
	static let moveEarlier = LocalizedStringResource("command.moveEarlier")
	static let moveLater = LocalizedStringResource("command.moveLater")

	static func moveTo(_ area: Arrangement.Area) -> LocalizedStringResource {
		switch area {
		case .rows:
			LocalizedStringResource("command.moveToRows")
		case .columns:
			LocalizedStringResource("command.moveToColumns")
		case .pages:
			LocalizedStringResource("command.moveToPages")
		}
	}
	static let hideFormulaPane = LocalizedStringResource("command.hideFormulaPane")
	static let createFormula = LocalizedStringResource("command.createFormula")
	static let deleteFormulas = LocalizedStringResource("command.deleteFormulas")
	static let functionsCommand = LocalizedStringResource("command.functions")
	static let createItemGroup = LocalizedStringResource("command.createItemGroup")
	static let itemGroup = LocalizedStringResource("command.itemGroup")
	static let ungroupItems = LocalizedStringResource("command.ungroupItems")
	static let addGroupSummary = LocalizedStringResource("command.addGroupSummary")
	static let collapseGroup = LocalizedStringResource("command.collapseGroup")
	static let expandGroup = LocalizedStringResource("command.expandGroup")
	static let deleteGroup = LocalizedStringResource("command.deleteGroup")
	static let worksheetMenu = LocalizedStringResource("command.worksheetMenu")
	static let toolbarGroup = LocalizedStringResource("toolbar.group")
	static let toolbarGroupSummary = LocalizedStringResource("toolbar.groupSummary")
	static let createWorksheet = LocalizedStringResource("command.createWorksheet")
	static let newWorksheet = LocalizedStringResource("command.newWorksheet")
	static let clearCommand = LocalizedStringResource("command.clear")
	static let checkFormulas = LocalizedStringResource("command.checkFormulas")
	static let markCells = LocalizedStringResource("command.markCells")
	static let markFormulas = LocalizedStringResource("command.markFormulas")
	static let menuCheck = LocalizedStringResource("contextMenu.check")
	static let menuDelete = LocalizedStringResource("contextMenu.delete")
	static let menuFormulaOverlap = LocalizedStringResource("contextMenu.formulaOverlap")
	static let menuNewFormula = LocalizedStringResource("contextMenu.newFormula")
	static let recalculate = LocalizedStringResource("command.recalculate")
	static let showInspector = LocalizedStringResource("command.showInspector")
	static let hideInspector = LocalizedStringResource("command.hideInspector")
	static let toolbarNewFormula = LocalizedStringResource("toolbar.newFormula")
	static let toolbarInspector = LocalizedStringResource("toolbar.inspector")

	// Undo action names
	static let actionAddItem = LocalizedStringResource("action.addItem")
	static let actionRenameItem = LocalizedStringResource("action.renameItem")
	static let actionDeleteItem = LocalizedStringResource("action.deleteItem")
	static let actionDeleteItems = LocalizedStringResource("action.deleteItems")
	static let actionEnterData = LocalizedStringResource("action.enterData")
	static let actionClear = LocalizedStringResource("action.clear")
	static let actionAddItems = LocalizedStringResource("action.addItems")
	static let actionAddCategory = LocalizedStringResource("action.addCategory")
	static let actionRenameCategory = LocalizedStringResource("action.renameCategory")
	static let actionDeleteCategory = LocalizedStringResource("action.deleteCategory")
	static let actionMoveCategory = LocalizedStringResource("action.moveCategory")
	static let actionEditFormula = LocalizedStringResource("action.editFormula")
	static let actionDeleteFormulas = LocalizedStringResource("action.deleteFormulas")
	static let actionInsertFormulaLine = LocalizedStringResource("action.insertFormulaLine")
	static let actionRenameGroup = LocalizedStringResource("action.renameGroup")
	static let actionDeleteGroup = LocalizedStringResource("action.deleteGroup")
	static let actionGroupItems = LocalizedStringResource("action.groupItems")
	static let actionUngroupItems = LocalizedStringResource("action.ungroupItems")
	static let actionAddGroupSummary = LocalizedStringResource("action.addGroupSummary")
	static let actionCollapseGroup = LocalizedStringResource("action.collapseGroup")
	static let actionExpandGroup = LocalizedStringResource("action.expandGroup")
	static let actionAddWorksheet = LocalizedStringResource("action.addWorksheet")
	static let actionMoveFormula = LocalizedStringResource("action.moveFormula")
	static let actionCheckFormulas = LocalizedStringResource("action.checkFormulas")
	static let actionChangeSettings = LocalizedStringResource("action.changeSettings")

	// Status bar
	static func nameInUse(_ name: String) -> LocalizedStringResource {
		LocalizedStringResource("status.nameInUse \(name)")
	}

	static let nameEmpty = LocalizedStringResource("status.nameEmpty")
	static let nameLineBreak = LocalizedStringResource("status.nameLineBreak")
	static let lastItem = LocalizedStringResource("status.lastItem")

	static func deletedDataCells(_ count: Int) -> LocalizedStringResource {
		LocalizedStringResource("status.deletedDataCells \(count)")
	}

	static func categoryLimit(_ limit: Int) -> LocalizedStringResource {
		LocalizedStringResource("status.categoryLimit \(limit)")
	}

	static func areaFull(_ limit: Int) -> LocalizedStringResource {
		LocalizedStringResource("status.areaFull \(limit)")
	}

	static let lastCategory = LocalizedStringResource("status.lastCategory")
	static let categoryHasItems = LocalizedStringResource("status.categoryHasItems")
	static let dragToAddItems = LocalizedStringResource("status.dragToAddItems")
	static let removeStoppedAtData = LocalizedStringResource("status.removeStoppedAtData")
	static let groupNotNeighbours = LocalizedStringResource("status.groupNotNeighbours")

	static func groupDepth(_ limit: Int) -> LocalizedStringResource {
		LocalizedStringResource("status.groupDepth \(limit)")
	}

	static let summaryInGroup = LocalizedStringResource("status.summaryInGroup")
	static let collapseNeedsSummary = LocalizedStringResource("status.collapseNeedsSummary")
	static let groupHasSummary = LocalizedStringResource("status.groupHasSummary")
	static let selectGroupFirst = LocalizedStringResource("status.selectGroupFirst")
	static let undo = LocalizedStringResource("status.undo")
	static let valueOverridesResult = LocalizedStringResource("status.valueOverridesResult")
	static let formulaOverlapButton = LocalizedStringResource("status.formulaOverlap")
	static let formulaOverlapHelp = LocalizedStringResource("status.formulaOverlapHelp")
	static let calc = LocalizedStringResource("status.calc")
	static let calcStale = LocalizedStringResource("status.calcStale")

	static func cycleIn(_ worksheets: String) -> LocalizedStringResource {
		LocalizedStringResource("status.cycleIn \(worksheets)")
	}

	// Create Items sheet
	static let createItemsTitle = LocalizedStringResource("createItems.title")
	static let numberOfItems = LocalizedStringResource("createItems.count")
	static let firstItemName = LocalizedStringResource("createItems.firstName")
	static let createBefore = LocalizedStringResource("createItems.before")
	static let create = LocalizedStringResource("createItems.create")
	static let cancel = LocalizedStringResource("createItems.cancel")

	// Add Group Summary sheet
	static let groupSummaryTitle = LocalizedStringResource("groupSummary.title")
	static let groupSummaryKind = LocalizedStringResource("groupSummary.kind")
	static let groupSummaryAdd = LocalizedStringResource("groupSummary.add")
	static let summaryNone = LocalizedStringResource("summary.none")

	static func summaryKind(_ kind: SummaryKind) -> LocalizedStringResource {
		switch kind {
		case .total:
			LocalizedStringResource("summary.total")
		case .average:
			LocalizedStringResource("summary.average")
		case .minimum:
			LocalizedStringResource("summary.minimum")
		case .maximum:
			LocalizedStringResource("summary.maximum")
		case .count:
			LocalizedStringResource("summary.count")
		case .standardDeviation:
			LocalizedStringResource("summary.standardDeviation")
		case .custom:
			LocalizedStringResource("summary.custom")
		}
	}

	// Settings
	static let settingsGeneral = LocalizedStringResource("settings.general")
	static let appearance = LocalizedStringResource("settings.appearance")
	static let appearanceSystem = LocalizedStringResource("settings.appearance.system")
	static let appearanceLight = LocalizedStringResource("settings.appearance.light")
	static let appearanceDark = LocalizedStringResource("settings.appearance.dark")
	static let showWorksheetGrid = LocalizedStringResource("settings.showWorksheetGrid")
	static let automaticGroupSummary = LocalizedStringResource("settings.automaticGroupSummary")
	static let overlapInfoForNewModels = LocalizedStringResource("settings.overlapInfoForNewModels")
	static let overlapInfoOff = LocalizedStringResource("settings.overlapInfo.off")
	static let overlapInfoOn = LocalizedStringResource("settings.overlapInfo.on")
	static let overlapInfoAudit = LocalizedStringResource("settings.overlapInfo.audit")

	// Inspector
	static let inspectorRecalc = LocalizedStringResource("inspector.recalc")
	static let inspectorFormulas = LocalizedStringResource("inspector.formulas")
	static let recalculateMode = LocalizedStringResource("inspector.recalculate")
	static let automatically = LocalizedStringResource("inspector.automatically")
	static let manually = LocalizedStringResource("inspector.manually")
	static let iterations = LocalizedStringResource("inspector.iterations")
	static let adjustIterations = LocalizedStringResource("inspector.adjustIterations")
	static let inspectorPages = LocalizedStringResource("inspector.pages")
	static let checking = LocalizedStringResource("inspector.checking")
	static let autoCheckFormulas = LocalizedStringResource("inspector.autoCheckFormulas")
	static let display = LocalizedStringResource("inspector.display")
	static let inlineFormulaErrors = LocalizedStringResource("inspector.inlineFormulaErrors")
	static let overlapInfo = LocalizedStringResource("inspector.overlapInfo")
	static let autoMarkCalculatedCells = LocalizedStringResource("inspector.autoMarkCalculatedCells")

	// Clear sheet
	static let clearTitle = LocalizedStringResource("clear.title")
	static let clearDataOnly = LocalizedStringResource("clear.dataOnly")
	static let clearDataAndCalculated = LocalizedStringResource("clear.dataAndCalculated")
	static let clearButton = LocalizedStringResource("clear.clear")

	// Formula Overlap popover
	static let overlapsThese = LocalizedStringResource("overlap.overlapsThese")
	static let overlappedByThese = LocalizedStringResource("overlap.overlappedByThese")
	static let overlapHandle = LocalizedStringResource("overlap.handle")
	static let moveUp = LocalizedStringResource("overlap.moveUp")
	static let moveDown = LocalizedStringResource("overlap.moveDown")

	static func overlapEntry(_ number: Int, _ text: String) -> LocalizedStringResource {
		LocalizedStringResource("overlap.entry \(number) \(text)")
	}

	// Formulas
	static let formulaWarnings = LocalizedStringResource("statusBar.formulaWarnings")
	static let statusChecked = LocalizedStringResource("formula.status.checked")
	static let statusError = LocalizedStringResource("formula.status.error")
	static let statusMismatch = LocalizedStringResource("formula.status.mismatch")
	static let statusCircular = LocalizedStringResource("formula.status.circular")
	static let statusUnchecked = LocalizedStringResource("formula.status.unchecked")

	/// Numbers of formulas, ascending, after a comma: the numbers are the
	/// formulas' names, written by the program.
	static func numberList(_ numbers: [Int]) -> String {
		numbers.map { $0.formatted() }.joined(separator: ", ")
	}

	/// One sentence for one formula and one for several: the number of
	/// formulas is not written in it.
	static func overlaps(_ numbers: [Int]) -> LocalizedStringResource {
		numbers.count == 1
			? LocalizedStringResource("formula.overlapsOne \(numberList(numbers))")
			: LocalizedStringResource("formula.overlapsMany \(numberList(numbers))")
	}

	static func overlappedBy(_ numbers: [Int]) -> LocalizedStringResource {
		numbers.count == 1
			? LocalizedStringResource("formula.overlappedByOne \(numberList(numbers))")
			: LocalizedStringResource("formula.overlappedByMany \(numberList(numbers))")
	}

	static func enteredOverResults(_ cells: String) -> LocalizedStringResource {
		LocalizedStringResource("formula.enteredOverResults \(cells)")
	}

	static func enteredOverResultsAndMore(_ cells: String, _ more: Int) -> LocalizedStringResource {
		LocalizedStringResource("formula.enteredOverResultsAndMore \(cells) \(more)")
	}

	static let markedHeading = LocalizedStringResource("accessibility.markedHeading")
	static let markFormulaComputes = LocalizedStringResource("accessibility.markFormulaComputes")
	static let markFormulaCovered = LocalizedStringResource("accessibility.markFormulaCovered")
	static let markComputes = LocalizedStringResource("accessibility.markComputes")
	static let markCovered = LocalizedStringResource("accessibility.markCovered")

	/// The sentence under a formula line.
	static func formulaProblem(_ kind: FormulaProblem.Kind) -> LocalizedStringResource {
		switch kind {
		case .unknownName(let name, suggestion: nil):
			LocalizedStringResource("formula.unknownName \(name)")
		case .unknownName(let name, suggestion: let suggestion?):
			LocalizedStringResource("formula.unknownNameSuggestion \(name) \(suggestion)")
		case .ambiguousName(let name, let example):
			LocalizedStringResource("formula.ambiguousName \(name) \(example)")
		case .unknownFunction(let name):
			LocalizedStringResource("formula.unknownFunction \(name)")
		case .missingClosingParenthesis:
			LocalizedStringResource("formula.missingClosingParenthesis")
		case .extraClosingParenthesis:
			LocalizedStringResource("formula.extraClosingParenthesis")
		case .missingClosingQuote:
			LocalizedStringResource("formula.missingClosingQuote")
		case .missingClosingApostrophe:
			LocalizedStringResource("formula.missingClosingApostrophe")
		case .missingClosingBracket:
			LocalizedStringResource("formula.missingClosingBracket")
		case .missingAfter(let text):
			LocalizedStringResource("formula.missingAfter \(text)")
		case .needsEquals:
			LocalizedStringResource("formula.needsEquals")
		case .leftSideNotReference:
			LocalizedStringResource("formula.leftSideNotReference")
		case .cannotUseHere(let text):
			LocalizedStringResource("formula.cannotUseHere \(text)")
		case .wrongArgumentCount(let function, 1):
			LocalizedStringResource("formula.needsOneValue \(function)")
		case .wrongArgumentCount(let function, let count):
			LocalizedStringResource("formula.needsValues \(function) \(count)")
		case .tooFewArguments(let function, 1):
			LocalizedStringResource("formula.needsAtLeastOneValue \(function)")
		case .tooFewArguments(let function, let minimum):
			LocalizedStringResource("formula.needsAtLeastValues \(function) \(minimum)")
		case .argumentCountRange(let function, let minimum, let maximum):
			LocalizedStringResource("formula.needsValuesRange \(function) \(minimum) \(maximum)")
		case .takesNoArguments(let function):
			LocalizedStringResource("formula.takesNoValues \(function)")
		case .needsReference(let function, let position):
			LocalizedStringResource("formula.needsReference \(function) \(position)")
		case .sameCategory(let first, let second, let category):
			LocalizedStringResource("formula.sameCategory \(first) \(second) \(category)")
		case .previousAndNext:
			LocalizedStringResource("formula.previousAndNext")
		case .positionAfterIn:
			LocalizedStringResource("formula.positionAfterIn")
		case .positionCategories:
			LocalizedStringResource("formula.positionCategories")
		case .positionOnLeft:
			LocalizedStringResource("formula.positionOnLeft")
		case .positionWithOtherWorksheet:
			LocalizedStringResource("formula.positionWithOtherWorksheet")
		case .functionAfterWorksheet:
			LocalizedStringResource("formula.functionAfterWorksheet")
		case .mismatch:
			LocalizedStringResource("formula.mismatch")
		case .circular:
			LocalizedStringResource("formula.circular")
		}
	}

	// Functions window
	static let functionsTitle = LocalizedStringResource("functions.title")
	static let functionsSearch = LocalizedStringResource("functions.search")
	static let functionsInsert = LocalizedStringResource("functions.insert")

	static let functionsReference = LocalizedStringResource("functions.reference")
	static let functionsAll = LocalizedStringResource("functions.all")
	static let functionsNoneFound = LocalizedStringResource("functions.noneFound")
	static let functionsChoose = LocalizedStringResource("functions.choose")

	static func functionCategory(_ category: FunctionCategory) -> LocalizedStringResource {
		switch category {
		case .calendar:
			LocalizedStringResource("functions.group.calendar")
		case .financial:
			LocalizedStringResource("functions.group.financial")
		case .group:
			LocalizedStringResource("functions.group.group")
		case .logical:
			LocalizedStringResource("functions.group.logical")
		case .mathematical:
			LocalizedStringResource("functions.group.mathematical")
		case .select:
			LocalizedStringResource("functions.group.select")
		case .special:
			LocalizedStringResource("functions.group.special")
		case .statistical:
			LocalizedStringResource("functions.group.statistical")
		case .string:
			LocalizedStringResource("functions.group.string")
		}
	}

	/// What a function does, from the `Functions` table: its first
	/// paragraph says what it gives, the next ones explain the arguments.
	static func functionDescription(_ name: String) -> LocalizedStringResource {
		LocalizedStringResource(String.LocalizationValue(stringLiteral: name), table: "Functions")
	}

	// Window parts
	static let worksheets = LocalizedStringResource("sidebar.worksheets")

	static func partTitle(worksheet: String, view: String) -> LocalizedStringResource {
		LocalizedStringResource("sidebar.partTitle \(worksheet) \(view)")
	}

	static let formulas = LocalizedStringResource("formulaPane.title")
	static let statusBar = LocalizedStringResource("statusBar.title")

	// Accessibility
	static let dataGrid = LocalizedStringResource("accessibility.dataGrid")
	static let rowHeaders = LocalizedStringResource("accessibility.rowHeaders")
	static let columnHeaders = LocalizedStringResource("accessibility.columnHeaders")
	static let cellEditor = LocalizedStringResource("accessibility.cellEditor")
	static let nameEditor = LocalizedStringResource("accessibility.nameEditor")
	static let categoryNameEditor = LocalizedStringResource("accessibility.categoryNameEditor")
	static let selectAllBox = LocalizedStringResource("accessibility.selectAll")
	static let selectionName = LocalizedStringResource("accessibility.selectionName")

	static let refiningValue = LocalizedStringResource("accessibility.refining")
	static let groupValue = LocalizedStringResource("accessibility.group")
	static let collapsedGroupValue = LocalizedStringResource("accessibility.collapsedGroup")
	static let summaryValue = LocalizedStringResource("accessibility.summary")
	static let collapsedSummaryValue = LocalizedStringResource("accessibility.collapsedSummary")

	static func previousPage(_ category: String) -> LocalizedStringResource {
		LocalizedStringResource("accessibility.previousPage \(category)")
	}

	static func nextPage(_ category: String) -> LocalizedStringResource {
		LocalizedStringResource("accessibility.nextPage \(category)")
	}

	static func pageMenu(_ category: String) -> LocalizedStringResource {
		LocalizedStringResource("accessibility.pageMenu \(category)")
	}

	static let paneDivider = LocalizedStringResource("accessibility.paneDivider")
	static let formulaEditor = LocalizedStringResource("accessibility.formulaEditor")
	static let formulaBar = LocalizedStringResource("accessibility.formulaBar")
	static let editAction = LocalizedStringResource("accessibility.edit")

	static func categoryTile(_ name: String) -> LocalizedStringResource {
		LocalizedStringResource("accessibility.categoryTile \(name)")
	}

	static func formulaLine(_ number: Int) -> LocalizedStringResource {
		LocalizedStringResource("accessibility.formulaLine \(number)")
	}

	// Document errors
	static let newerVersion = LocalizedStringResource("error.newerVersion")
	static let unreadable = LocalizedStringResource("error.unreadable")
	static let unreadableRecovery = LocalizedStringResource("error.unreadableRecovery")
	static let newerVersionRecovery = LocalizedStringResource("error.newerVersionRecovery")

	// Views, Browser and hidden items
	static let actionAddView = LocalizedStringResource("action.addView")
	static let actionRenameWorksheet = LocalizedStringResource("action.renameWorksheet")
	static let actionRenameView = LocalizedStringResource("action.renameView")
	static let actionDeleteWorksheet = LocalizedStringResource("action.deleteWorksheet")
	static let actionDeleteView = LocalizedStringResource("action.deleteView")
	static let actionDuplicateWorksheet = LocalizedStringResource("action.duplicateWorksheet")
	static let actionPasteWorksheet = LocalizedStringResource("action.pasteWorksheet")
	static let actionEditNote = LocalizedStringResource("action.editNote")
	static let actionChangeViewSettings = LocalizedStringResource("action.changeViewSettings")
	static let actionHideItems = LocalizedStringResource("action.hideItems")
	static let actionShowItems = LocalizedStringResource("action.showItems")
	static let actionShowAll = LocalizedStringResource("action.showAll")

	static func worksheetNameInUse(_ name: String) -> LocalizedStringResource {
		LocalizedStringResource("status.worksheetNameInUse \(name)")
	}

	static func viewNameInUse(_ name: String) -> LocalizedStringResource {
		LocalizedStringResource("status.viewNameInUse \(name)")
	}

	static let lastWorksheet = LocalizedStringResource("status.lastWorksheet")
	static let hidesEverything = LocalizedStringResource("status.hidesEverything")

	static func viewLimit(_ limit: Int) -> LocalizedStringResource {
		LocalizedStringResource("status.viewLimit \(limit)")
	}

	static let openInAnotherWindow = LocalizedStringResource("sidebar.openInAnotherWindow")
	static let openInNewWindow = LocalizedStringResource("command.openInNewWindow")
	static let newView = LocalizedStringResource("command.newView")
	static let createView = LocalizedStringResource("command.createView")
	static let duplicateWorksheet = LocalizedStringResource("command.duplicateWorksheet")
	static let menuCopy = LocalizedStringResource("contextMenu.copy")
	static let menuPaste = LocalizedStringResource("contextMenu.paste")
	static let hideItems = LocalizedStringResource("command.hideItems")
	static let showItems = LocalizedStringResource("command.showItems")
	static let showAll = LocalizedStringResource("command.showAll")
	static let openSampleModel = LocalizedStringResource("command.openSampleModel")

	// About and license
	static let aboutCommand = LocalizedStringResource("command.about")
	static func aboutVersion(_ version: String) -> LocalizedStringResource {
		LocalizedStringResource("about.version \(version)")
	}
	static let aboutCopyright = LocalizedStringResource("about.copyright")
	static let aboutDesignedBy = LocalizedStringResource("about.designedBy")
	static let aboutGeneratedBy = LocalizedStringResource("about.generatedBy")
	static let aboutBorrowed = LocalizedStringResource("about.borrowed")
	static let aboutNameMeaning = LocalizedStringResource("about.nameMeaning")
	static let aboutLicensing = LocalizedStringResource("about.licensing")
	static let aboutClose = LocalizedStringResource("about.close")
	static let licenseTitle = LocalizedStringResource("license.title")

	static func hiddenItems(_ names: String) -> LocalizedStringResource {
		LocalizedStringResource("accessibility.hiddenItems \(names)")
	}

	static let inspectorView = LocalizedStringResource("inspector.view")
	static let inspectorNotes = LocalizedStringResource("inspector.notes")
	static let inThisViewShow = LocalizedStringResource("inspector.inThisViewShow")
	static let rowItemNames = LocalizedStringResource("inspector.rowItemNames")
	static let columnItemNames = LocalizedStringResource("inspector.columnItemNames")
	static let pageItemNames = LocalizedStringResource("inspector.pageItemNames")
	static let itemMarkers = LocalizedStringResource("inspector.itemMarkers")
	static let itemGridLines = LocalizedStringResource("inspector.itemGridLines")
	static let cellGridLines = LocalizedStringResource("inspector.cellGridLines")
	static let worksheetGridSetting = LocalizedStringResource("inspector.worksheetGrid")
	static let categoryTiles = LocalizedStringResource("inspector.categoryTiles")
	static let pageBreaks = LocalizedStringResource("inspector.pageBreaks")
	static let rowItemLayout = LocalizedStringResource("inspector.rowItemLayout")
	static let rowLayoutBlock = LocalizedStringResource("inspector.rowLayoutBlock")
	static let rowLayoutOutline = LocalizedStringResource("inspector.rowLayoutOutline")
	static let applyStylesToAllViews = LocalizedStringResource("inspector.applyStylesToAllViews")
	static let autoMarkCalculatingFormulas = LocalizedStringResource("inspector.autoMarkCalculatingFormulas")

	// Formats and styles
	static let actionChangeFormat = LocalizedStringResource("action.changeFormat")
	static let actionChangeStyle = LocalizedStringResource("action.changeStyle")
	static let actionEditFormats = LocalizedStringResource("action.editFormats")
	static let actionResize = LocalizedStringResource("action.resize")
	static let addFormat = LocalizedStringResource("formats.add")
	static let deleteFormat = LocalizedStringResource("formats.delete")
	static let done = LocalizedStringResource("common.done")
	static let formatsTitle = LocalizedStringResource("formats.title")
	static let newFormat = LocalizedStringResource("formats.newFormat")
	static let formatInList = LocalizedStringResource("formats.inList")
	static let alignSmart = LocalizedStringResource("style.alignSmart")
	static let alignLeft = LocalizedStringResource("style.alignLeft")
	static let alignCenter = LocalizedStringResource("style.alignCenter")
	static let alignRight = LocalizedStringResource("style.alignRight")
	static let alignmentMenu = LocalizedStringResource("command.alignmentMenu")
	static let autoFormatCells = LocalizedStringResource("settings.autoFormatCells")
	static let replicateStyles = LocalizedStringResource("settings.replicateStyles")
	static let defaultFont = LocalizedStringResource("settings.defaultFont")
	static let monospaceFont = LocalizedStringResource("settings.monospaceFont")
	static let systemMonospacedFont = LocalizedStringResource("settings.systemMonospacedFont")
	static let units = LocalizedStringResource("settings.units")
	static let sortNumbers = LocalizedStringResource("settings.sortNumbers")
	static let sortFirst = LocalizedStringResource("settings.sortFirst")
	static let sortLast = LocalizedStringResource("settings.sortLast")
	static let customColors = LocalizedStringResource("settings.customColors")
	static let markColor = LocalizedStringResource("settings.markColor")
	static let defaultMarkColor = LocalizedStringResource("settings.defaultMarkColor")
	static let restoreDefaults = LocalizedStringResource("settings.restoreDefaults")
	static let automaticColor = LocalizedStringResource("style.automaticColor")
	static let noFill = LocalizedStringResource("style.noFill")
	static let bold = LocalizedStringResource("command.bold")
	static let italic = LocalizedStringResource("command.italic")
	static let underline = LocalizedStringResource("command.underline")
	static let strikethrough = LocalizedStringResource("command.strikethrough")
	static let clearStylesOnly = LocalizedStringResource("clear.stylesOnly")
	static let colors = LocalizedStringResource("style.colors")
	static let currency = LocalizedStringResource("format.currency")
	static let decimalPlaces = LocalizedStringResource("format.decimalPlaces")
	static let editFormats = LocalizedStringResource("command.editFormats")
	static let fillColor = LocalizedStringResource("style.fillColor")
	static let textColor = LocalizedStringResource("style.textColor")
	static let fontFamily = LocalizedStringResource("style.fontFamily")
	static let fontMenu = LocalizedStringResource("command.fontMenu")
	static let fontSize = LocalizedStringResource("style.fontSize")
	static let formatCustom = LocalizedStringResource("format.custom")
	static let formatDateTime = LocalizedStringResource("format.dateTime")
	static let formatGeneral = LocalizedStringResource("format.general")
	static let formatNumber = LocalizedStringResource("format.number")
	static let formatMenu = LocalizedStringResource("command.formatMenu")
	static let numberFormatMenu = LocalizedStringResource("command.numberFormatMenu")
	static let inspectorStyle = LocalizedStringResource("inspector.style")
	static let lineColor = LocalizedStringResource("style.lineColor")
	static let lines = LocalizedStringResource("style.lines")
	static let lineScopeLabel = LocalizedStringResource("style.lineScope")
	static let lineStyleLabel = LocalizedStringResource("style.lineStyle")
	static let negativeInParentheses = LocalizedStringResource("format.negativeInParentheses")
	static let percent = LocalizedStringResource("format.percent")
	static let scientific = LocalizedStringResource("format.scientific")
	static let thousandsSeparator = LocalizedStringResource("format.thousandsSeparator")
	static let resizeHide = LocalizedStringResource("status.resizeHide")
	static let selectionFont = LocalizedStringResource("accessibility.selectionFont")
	static let selectionFormat = LocalizedStringResource("accessibility.selectionFormat")
	static let showFonts = LocalizedStringResource("command.showFonts")
	static let styleFormat = LocalizedStringResource("style.format")
	static let systemFont = LocalizedStringResource("style.systemFont")

	static func lineStyle(_ value: LineStyle) -> LocalizedStringResource {
		switch value {
		case .none: LocalizedStringResource("lineStyle.none")
		case .thin: LocalizedStringResource("lineStyle.thin")
		case .medium: LocalizedStringResource("lineStyle.medium")
		case .thick: LocalizedStringResource("lineStyle.thick")
		case .double: LocalizedStringResource("lineStyle.double")
		case .dashed: LocalizedStringResource("lineStyle.dashed")
		case .dotted: LocalizedStringResource("lineStyle.dotted")
		case .dashDot: LocalizedStringResource("lineStyle.dashDot")
		}
	}

	static func lineScope(_ value: LineScope) -> LocalizedStringResource {
		switch value {
		case .selectedItem: LocalizedStringResource("lineScope.selectedItem")
		case .levelGrid: LocalizedStringResource("lineScope.levelGrid")
		case .levelDivider: LocalizedStringResource("lineScope.levelDivider")
		case .allGrid: LocalizedStringResource("lineScope.allGrid")
		case .allDividers: LocalizedStringResource("lineScope.allDividers")
		case .topBottom: LocalizedStringResource("lineScope.topBottom")
		case .leftRight: LocalizedStringResource("lineScope.leftRight")
		}
	}

	static func regionFormat(_ value: NumberFormat.RegionStyle) -> LocalizedStringResource {
		switch value {
		case .shortDate: LocalizedStringResource("regionFormat.shortDate")
		case .mediumDate: LocalizedStringResource("regionFormat.mediumDate")
		case .longDate: LocalizedStringResource("regionFormat.longDate")
		case .shortTime: LocalizedStringResource("regionFormat.shortTime")
		case .mediumTime: LocalizedStringResource("regionFormat.mediumTime")
		}
	}

	static func unitName(_ value: Units) -> LocalizedStringResource {
		switch value {
		case .inches: LocalizedStringResource("unit.inches")
		case .centimeters: LocalizedStringResource("unit.centimeters")
		case .points: LocalizedStringResource("unit.points")
		case .picas: LocalizedStringResource("unit.picas")
		}
	}

	static func emphasis(_ value: Emphasis) -> LocalizedStringResource {
		switch value {
		case .bold: LocalizedStringResource("emphasis.bold")
		case .italic: LocalizedStringResource("emphasis.italic")
		case .underline: LocalizedStringResource("emphasis.underline")
		case .strikethrough: LocalizedStringResource("emphasis.strikethrough")
		}
	}

	static func customColor(_ number: Int) -> LocalizedStringResource {
		LocalizedStringResource("settings.customColor \(number)")
	}

	static func fontDescription(_ family: String, _ size: String) -> LocalizedStringResource {
		LocalizedStringResource("status.font \(family) \(size)")
	}

	static func formatPreview(_ text: String) -> LocalizedStringResource {
		LocalizedStringResource("formats.preview \(text)")
	}

	static func resizeWidth(_ size: String) -> LocalizedStringResource {
		LocalizedStringResource("status.resizeWidth \(size)")
	}

	static func resizeHeight(_ size: String) -> LocalizedStringResource {
		LocalizedStringResource("status.resizeHeight \(size)")
	}

	/// A size written with the symbol of its unit.
	static func size(_ value: String, in unit: Units) -> LocalizedStringResource {
		switch unit {
		case .inches: LocalizedStringResource("size.inches \(value)")
		case .centimeters: LocalizedStringResource("size.centimeters \(value)")
		case .points: LocalizedStringResource("size.points \(value)")
		case .picas: LocalizedStringResource("size.picas \(value)")
		}
	}

	static func formatError(_ error: any Error) -> LocalizedStringResource {
		switch error as? FormatCodeError {
		case .unclosedQuote?: LocalizedStringResource("formats.unclosedQuote")
		case .trailingBackslash?: LocalizedStringResource("formats.trailingBackslash")
		case .tooManySections?: LocalizedStringResource("formats.tooManySections")
		default: LocalizedStringResource("formats.invalid")
		}
	}
}

// MARK: Bulk editing

nonisolated extension Strings {
	static let actionCut = LocalizedStringResource("action.cut")
	static let actionPaste = LocalizedStringResource("action.paste")
	static let actionPasteSpecial = LocalizedStringResource("action.pasteSpecial")
	static let actionDataFill = LocalizedStringResource("action.dataFill")
	static let actionSortItems = LocalizedStringResource("action.sortItems")
	static let actionMoveItems = LocalizedStringResource("action.moveItems")
	static let menuCut = LocalizedStringResource("contextMenu.cut")
	static let pasteSpecialCommand = LocalizedStringResource("command.pasteSpecial")
	static let dataFillCommand = LocalizedStringResource("command.dataFill")
	static let sortItemsCommand = LocalizedStringResource("command.sortItems")
	static let pasteSpecialTitle = LocalizedStringResource("pasteSpecial.title")
	static let pasteSpecialPaste = LocalizedStringResource("pasteSpecial.paste")
	static let pasteSpecialValues = LocalizedStringResource("pasteSpecial.values")
	static let pasteSpecialStyles = LocalizedStringResource("pasteSpecial.styles")
	static let pasteSpecialPasteValues = LocalizedStringResource("pasteSpecial.pasteValues")
	static let pasteSpecialReplace = LocalizedStringResource("pasteSpecial.replace")
	static let pasteSpecialAdd = LocalizedStringResource("pasteSpecial.add")
	static let pasteSpecialSubtract = LocalizedStringResource("pasteSpecial.subtract")
	static let pasteSpecialEmptyOnly = LocalizedStringResource("pasteSpecial.emptyOnly")
	static let pasteSpecialTranspose = LocalizedStringResource("pasteSpecial.transpose")
	static let pasteSpecialButton = LocalizedStringResource("pasteSpecial.button")
	static let dataFillTitle = LocalizedStringResource("dataFill.title")
	static let dataFillStart = LocalizedStringResource("dataFill.start")
	static let dataFillStep = LocalizedStringResource("dataFill.step")
	static let dataFillEnd = LocalizedStringResource("dataFill.end")
	static let dataFillStepType = LocalizedStringResource("dataFill.stepType")
	static let dataFillLinear = LocalizedStringResource("dataFill.linear")
	static let dataFillGeometric = LocalizedStringResource("dataFill.geometric")
	static let dataFillByDays = LocalizedStringResource("dataFill.byDays")
	static let dataFillByWeeks = LocalizedStringResource("dataFill.byWeeks")
	static let dataFillByMonths = LocalizedStringResource("dataFill.byMonths")
	static let dataFillByYears = LocalizedStringResource("dataFill.byYears")
	static let dataFillOrder = LocalizedStringResource("dataFill.order")
	static let dataFillByRow = LocalizedStringResource("dataFill.byRow")
	static let dataFillByColumn = LocalizedStringResource("dataFill.byColumn")
	static let dataFillButton = LocalizedStringResource("dataFill.button")
	static let sortTitle = LocalizedStringResource("sort.title")
	static let sortBy = LocalizedStringResource("sort.by")
	static let sortCellContents = LocalizedStringResource("sort.cellContents")
	static let sortItemNames = LocalizedStringResource("sort.itemNames")
	static let sortFirstKey = LocalizedStringResource("sort.firstKey")
	static let sortSecondKey = LocalizedStringResource("sort.secondKey")
	static let sortThirdKey = LocalizedStringResource("sort.thirdKey")
	static let sortNoKey = LocalizedStringResource("sort.noKey")
	static let sortAscending = LocalizedStringResource("sort.ascending")
	static let sortDescending = LocalizedStringResource("sort.descending")
	static let sortIgnoreCase = LocalizedStringResource("sort.ignoreCase")
	static let sortButton = LocalizedStringResource("sort.button")
	static let sortDirection = LocalizedStringResource("sort.direction")
	static let sortChooseInGrid = LocalizedStringResource("sort.chooseInGrid")
	static let sortPickHint = LocalizedStringResource("status.sortPickHint")
	static let pasteOverridesResults = LocalizedStringResource("status.pasteOverridesResults")
	static let fillOverridesResults = LocalizedStringResource("status.fillOverridesResults")
	static let pasteTruncated = LocalizedStringResource("status.pasteTruncated")
	static let pastePartial = LocalizedStringResource("status.pastePartial")
	static let pasteNeedsItems = LocalizedStringResource("status.pasteNeedsItems")
	static let fillStartInvalid = LocalizedStringResource("status.fillStartInvalid")
	static let fillStepInvalid = LocalizedStringResource("status.fillStepInvalid")
	static let fillEndInvalid = LocalizedStringResource("status.fillEndInvalid")
	static let fillTimeNeedsTimeStep = LocalizedStringResource("status.fillTimeNeedsTimeStep")
	static let fillTimesInNames = LocalizedStringResource("status.fillTimesInNames")
	static let fillNoProgress = LocalizedStringResource("status.fillNoProgress")

	// Import and export of text
	static let importTextCommand = LocalizedStringResource("command.importText")
	static let exportTextCommand = LocalizedStringResource("command.exportText")
	static let actionImportText = LocalizedStringResource("action.importText")
	static let importTextTitle = LocalizedStringResource("importText.title")
	static let importAs = LocalizedStringResource("importText.importAs")
	static let importNewModel = LocalizedStringResource("importText.newModel")
	static let importCurrentModel = LocalizedStringResource("importText.currentModel")
	static let importFirstRow = LocalizedStringResource("importText.firstRow")
	static let importFirstColumn = LocalizedStringResource("importText.firstColumn")
	static let importEncoding = LocalizedStringResource("importText.encoding")
	static let importPreview = LocalizedStringResource("importText.preview")
	static let importButton = LocalizedStringResource("importText.button")
	static let importCannotDecode = LocalizedStringResource("importText.cannotDecode")
	static let importEmpty = LocalizedStringResource("importText.empty")
	static let importCannotOpen = LocalizedStringResource("status.importCannotOpen")
	static let importRenamed = LocalizedStringResource("status.importRenamed")
	static let textDelimiter = LocalizedStringResource("textFile.delimiter")
	static let delimiterTab = LocalizedStringResource("textFile.tab")
	static let delimiterComma = LocalizedStringResource("textFile.comma")
	static let delimiterSemicolon = LocalizedStringResource("textFile.semicolon")
	static let delimiterSpace = LocalizedStringResource("textFile.space")
	static let delimiterOther = LocalizedStringResource("textFile.other")
	static let delimiterOtherCharacter = LocalizedStringResource("textFile.otherCharacter")
	static let exportTextTitle = LocalizedStringResource("exportText.title")
	static let exportExport = LocalizedStringResource("exportText.export")
	static let exportItemNames = LocalizedStringResource("exportText.itemNames")
	static let exportFormattedValues = LocalizedStringResource("exportText.formattedValues")
	static let exportViewSeparator = LocalizedStringResource("exportText.viewSeparator")
	static let exportScope = LocalizedStringResource("exportText.scope")
	static let exportCurrentView = LocalizedStringResource("exportText.currentView")
	static let exportOpenViews = LocalizedStringResource("exportText.openViews")
	static let exportEntireModel = LocalizedStringResource("exportText.entireModel")
	static let exportButton = LocalizedStringResource("exportText.button")
	static let exportUntitled = LocalizedStringResource("exportText.untitled")
	static let exportFailed = LocalizedStringResource("status.exportFailed")

	static func encoding(_ encoding: TextEncoding) -> LocalizedStringResource {
		switch encoding {
		case .automatic: LocalizedStringResource("encoding.automatic")
		case .utf8: LocalizedStringResource("encoding.utf8")
		case .utf16: LocalizedStringResource("encoding.utf16")
		case .windowsLatin1: LocalizedStringResource("encoding.windowsLatin1")
		case .isoLatin1: LocalizedStringResource("encoding.isoLatin1")
		case .macRoman: LocalizedStringResource("encoding.macRoman")
		case .dosLatin1: LocalizedStringResource("encoding.dosLatin1")
		case .dosLatinUS: LocalizedStringResource("encoding.dosLatinUS")
		}
	}
}
