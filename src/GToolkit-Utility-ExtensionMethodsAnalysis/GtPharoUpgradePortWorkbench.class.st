"
I am report 2, the Port workbench for a major upgrade. I show the impacts of the same engine and rules as the Upgrade check, as a work list: grouped by load phase, by root cause and by GT repository (the owner), with the version-specific GT code they touch.
Root causes: one rename, one removed class or method, one missing selector, one send not understood, one GT patch with changed Pharo callers (Indirect) is one item. An impact whose GT method is itself the root cause of another item joins that item: one GT method is in one item.
Load phases, the earliest of the item's findings: 1 load stoppers (GT code on a removed class, a GT redefinition of a renamed class, syntax and declaration errors, a class GT redefines whose slots clash with or lose Pharo's, a failing finding in a baseline or Metacello package; a reference through an alias is not one, it does not fail), 2 Lost changes and additions, 3 the other failing findings, 4 the same in tests and examples (a -Tests package, a class named *Examples or a TestCase subclass), 5 review only (silentRisks).
Findings have stable ids (GtPharoUpgradeImpact>>#findingId); a STON tracking file keeps the ids and the base labels of the last recorded run (for the delta; a warning when they are of another base pair) and the accepted findings with a note (accept:because: takes an impact or its id).
"
Class {
	#name : #GtPharoUpgradePortWorkbench,
	#superclass : #Object,
	#instVars : [
		'report',
		'versionCode',
		'trackingFile',
		'previousRun',
		'trackedBases',
		'accepted',
		'workItems'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradePortWorkbench class >> loadStopperRuleNames [
	"GT code that cannot be defined or loaded over the new base"

	^ #(#subclassOfRemovedClass #extensionOfRemovedClass #redefinitionOfRenamedClass #syntaxError #declarationError)
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench class >> phaseTitles [
	^ #('1 load stoppers' '2 forks' '3 GT code' '4 tests and examples' '5 silent changes')
]

{ #category : #'instance creation' }
GtPharoUpgradePortWorkbench class >> report: anImpactReport trackingFile: aFileReference [
	^ self new setReport: anImpactReport trackingFile: aFileReference
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench class >> silentRisks [
	^ #(#drift #indirect #shadowing #backport #deprecated)
]

{ #category : #tracking }
GtPharoUpgradePortWorkbench >> accept: anImpactOrFindingId because: aString [
	"Takes an impact or its finding id, as the Delta and Accepted views show it"

	accepted
		at: (anImpactOrFindingId isString
				ifTrue: [ anImpactOrFindingId ]
				ifFalse: [ anImpactOrFindingId findingId ])
		put: aString.
	workItems := nil.
	self writeTracking
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench >> accepted [
	^ accepted
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> computeWorkItems [
	"An impact whose GT method is itself the root cause of another item joins that item: one GT method, one work item"

	| open causes causeByName byRootCause |
	open := self openImpacts asArray.
	causes := open collect: [ :each | self rootCauseOf: each ].
	causeByName := Dictionary new.
	causes do: [ :each | causeByName at: each asString put: each ].
	byRootCause := OrderedDictionary new.
	open
		with: causes
		do: [ :anImpact :aCause | 
			| cause |
			cause := aCause.
			anImpact gtKey
				ifNotNil: [ :aKey | 
					aKey asString = cause asString
						ifFalse: [ cause := causeByName at: aKey asString ifAbsent: [ cause ] ] ].
			(byRootCause at: cause ifAbsentPut: [ OrderedCollection new ]) add: anImpact ].
	^ ((byRootCause associations
		collect: [ :each | self workItemAt: each key impacts: each value ])
		asSortedCollection: [ :a :b | 
			a phase < b phase
				or: [ a phase = b phase and: [ a impacts size >= b impacts size ] ] ])
		asArray
]

{ #category : #tracking }
GtPharoUpgradePortWorkbench >> currentBases [
	^ {(report imageAt: #old) label.
		(report imageAt: #new) label}
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench >> findingIds [
	^ (self impacts collect: [ :each | each findingId ]) asSet
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtAcceptedFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Accepted';
		priority: 9;
		question: 'Which findings did we accept, and why?';
		items: [ accepted associations asSortedCollection: [ :a :b | a key < b key ] ];
		column: 'Finding' text: [ :each | each key ];
		column: 'Note' text: [ :each | each value ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtByOwnerFor: aView [
	<gtView>
	^ self
		workTreeIn: aView
		title: 'By owner'
		priority: 3
		question: 'Which GT repositories have porting work, and which items?'
		groups: [ self ownerGroups ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtCompileProblemsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Compile problems';
		priority: 6;
		question: 'Which GT sources fail in the new base but not in the old one?';
		items: [ self newCompileProblems ];
		column: 'Method' text: [ :each | each key ];
		column: 'Problem' text: [ :each | each description ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtDeltaFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Delta';
		priority: 8;
		question: 'Which findings are new since the recorded run, and which are gone?';
		items: [ (self newImpacts collect: [ :each | 'new' -> each findingId ])
				, (self resolvedFindingIds collect: [ :each | 'resolved' -> each ]) ];
		column: 'Status'
			text: [ :each | each key ]
			width: 80;
		column: 'Finding' text: [ :each | each value ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtRenameCandidatesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Rename candidates';
		priority: 4.5;
		question: 'Was a removed class without an alias perhaps renamed? Candidates by selector similarity, to confirm by hand';
		items: [ self renameCandidates ];
		column: 'Removed class'
			text: [ :each | each key ]
			width: 250;
		column: 'Candidates (Jaccard of selectors)'
			text: [ :each | 
				each value
					ifEmpty: [ 'none' ]
					ifNotEmpty: [ :some | ', ' join: (some collect: [ :aCandidate | aCandidate printString ]) ] ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtRenamesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Renames';
		priority: 4;
		question: 'Which Pharo renames reach GT code, and how much of it?';
		items: [ self renameItems ];
		column: 'Rename' text: [ :each | each rootCause ];
		column: 'Findings'
			text: [ :each | each impacts size ]
			width: 70;
		column: 'Owners' text: [ :each | ', ' join: each owners ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Port workbench';
		priority: 1;
		question: 'How much porting work does the new base ask for, and what changed since the recorded run?';
		items: [ self summaryItems ];
		column: 'Item' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtThreeWayClassesFor: aView [
	<gtView>
	^ aView columnedList
		title: '3-way classes';
		priority: 5;
		question: 'Which class definitions do Pharo and GT both change, and how?';
		items: [ self threeWayMerges ];
		column: 'Class'
			text: [ :each | each name ]
			width: 200;
		column: '3-way' text: [ :each | each description ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtVersionCodeFor: aView [
	<gtView>
	^ aView forward
		title: 'Version-specific code';
		priority: 7;
		object: [ versionCode ];
		view: #gtItemsFor:
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> gtWorkListFor: aView [
	<gtView>
	^ self
		workTreeIn: aView
		title: 'Work list'
		priority: 2
		question: 'What do I fix first: which root causes, in which load phase?'
		groups: [ self phaseGroups ]
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench >> impacts [
	^ report impacts
]

{ #category : #tracking }
GtPharoUpgradePortWorkbench >> isAccepted: anImpact [
	^ accepted includesKey: anImpact findingId
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> isLoadStopper: anImpact [
	"Code that cannot be defined or loaded over the new base: a class-definition problem, a class GT redefines whose slots clash with or lose Pharo's, or a failing impact on a baseline or on Metacello. A reference through an alias still compiles and does not fail, so it never stops the load"

	(self class loadStopperRuleNames includes: anImpact ruleName)
		ifTrue: [ ^ true ].
	(self isSlotConflictOfARedefinedClass: anImpact) ifTrue: [ ^ true ].
	anImpact isFailing ifFalse: [ ^ false ].
	^ anImpact packageName
		ifNil: [ false ]
		ifNotNil: [ :aName | (aName beginsWith: 'BaselineOf') or: [ aName beginsWith: 'Metacello' ] ]
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> isSlotConflictOfARedefinedClass: anImpact [
	^ anImpact ruleName = #classRedefinition
		and: [ (anImpact row isPresentIn: #new)
				and: [ (GtPharoUpgradeClassMerge row: anImpact row) hasSlotConflict ] ]
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> isTestOrExample: anImpact [
	"Pharo's rule for test packages (Package>>#isTestPackage: a -Tests suffix or segment), a TestCase subclass in GT's image, or GT's naming of example classes (*Examples). A package name such as GToolkit-Examples, the examples engine, is real code"

	| packageName className |
	packageName := anImpact packageName.
	(packageName notNil
		and: [ (packageName endsWith: '-Tests' caseSensitive: false)
				or: [ packageName includesSubstring: '-Tests-' caseSensitive: false ] ])
		ifTrue: [ ^ true ].
	className := anImpact gtClassName.
	className ifNil: [ ^ false ].
	^ (className endsWith: 'Examples')
		or: [ self table isTestCaseClass: className ]
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> newCompileProblems [
	^ self table compileCheck
		ifNil: [ #() ]
		ifNotNil: [ :aCheck | aCheck newProblems ]
]

{ #category : #delta }
GtPharoUpgradePortWorkbench >> newImpacts [
	"Findings the previous recorded run did not have; none without a previous run"

	previousRun ifNil: [ ^ GtPharoUpgradeImpactGroup withAll: #() ].
	^ self impacts reject: [ :each | previousRun includes: each findingId ]
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench >> openImpacts [
	^ self impacts reject: [ :each | self isAccepted: each ]
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> ownerGroups [
	"An item whose code several repositories own is in each of their groups, with the findings on that repository's code"

	| byOwner |
	byOwner := Dictionary new.
	self workItems
		do: [ :anItem | 
			anItem owners
				do: [ :anOwner | 
					(byOwner at: anOwner ifAbsentPut: [ OrderedCollection new ])
						add: (self partOf: anItem ownedBy: anOwner) ] ].
	^ (byOwner keys asSortedCollection
		collect: [ :each | GtPharoUpgradeWorkGroup title: each items: (byOwner at: each) asArray ])
		asArray
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> ownerOf: anImpact [
	"The GT repository that holds the code; Pharo's own code has no GT owner"

	| packageName |
	packageName := anImpact packageName.
	packageName ifNil: [ ^ 'unknown' ].
	^ (self table origin repositoryOf: packageName)
		ifNil: [ (self table origin isGtPackage: packageName)
				ifTrue: [ 'GT, repository unknown' ]
				ifFalse: [ 'pharo base' ] ]
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> partOf: aWorkItem ownedBy: anOwner [
	^ GtPharoUpgradeWorkItem
		rootCause: aWorkItem rootCause
		impacts: (aWorkItem impacts select: [ :each | (self ownerOf: each) = anOwner ])
		phase: aWorkItem phase
		owners: {anOwner}
		versionItems: aWorkItem versionItems
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> phaseGroups [
	^ (1 to: self class phaseTitles size)
		collect: [ :aPhase | 
			GtPharoUpgradeWorkGroup
				title: (self class phaseTitles at: aPhase)
				items: (self workItems select: [ :each | each phase = aPhase ]) asArray ]
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> phaseOf: anImpact [
	(self isLoadStopper: anImpact) ifTrue: [ ^ 1 ].
	(#(#lostChange #lostAddition) includes: anImpact risk) ifTrue: [ ^ 2 ].
	(self class silentRisks includes: anImpact risk) ifTrue: [ ^ 5 ].
	(self isTestOrExample: anImpact) ifTrue: [ ^ 4 ].
	^ 3
]

{ #category : #printing }
GtPharoUpgradePortWorkbench >> printOn: aStream [
	aStream
		nextPutAll: 'Port workbench (';
		print: self workItems size;
		nextPutAll: ' work items, ';
		print: self impacts size;
		nextPutAll: ' findings)'
]

{ #category : #tracking }
GtPharoUpgradePortWorkbench >> readTracking [
	| tracking |
	tracking := trackingFile exists
			ifTrue: [ STON fromString: trackingFile contents ]
			ifFalse: [ Dictionary new ].
	previousRun := (tracking at: 'findings' ifAbsent: [ nil ])
			ifNotNil: [ :someIds | someIds asSet ].
	accepted := tracking at: 'accepted' ifAbsent: [ Dictionary new ].
	trackedBases := (tracking includesKey: 'oldBase')
			ifTrue: [ {tracking at: 'oldBase'.
					tracking at: 'newBase' ifAbsent: [ nil ]} ]
			ifFalse: [ nil ]
]

{ #category : #tracking }
GtPharoUpgradePortWorkbench >> recordRun [
	"The findings of this run become the previous run of the next one"

	previousRun := self findingIds.
	trackedBases := self currentBases.
	self writeTracking
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> removedClassNameOf: anImpact [
	"The class of the impact's row, when Pharo removed it"

	^ (self table isRemovedClass: anImpact row className)
		ifTrue: [ anImpact row className ]
		ifFalse: [ nil ]
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> renameCandidates [
	"Fallback for the removed classes without an alias: removed class name -> candidates from selector similarity"

	| candidates names |
	candidates := GtPharoUpgradeRenameCandidates table: self table.
	names := (self openImpacts collect: [ :each | self removedClassNameOf: each ])
			asSet
			reject: [ :each | each isNil or: [ ((self table snapshotAt: #new) aliasTargetOf: each) notNil ] ].
	^ (names asSortedCollection
		collect: [ :each | each -> (candidates candidatesFor: each) ]) asArray
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> renameItems [
	^ self workItems
		select: [ :each | each rootCause asString beginsWith: 'rename ' ]
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench >> report [
	^ report
]

{ #category : #delta }
GtPharoUpgradePortWorkbench >> resolvedFindingIds [
	| current |
	previousRun ifNil: [ ^ #() ].
	current := self findingIds.
	^ (previousRun reject: [ :each | current includes: each ]) asSortedCollection
		asArray
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> rootCauseOf: anImpact [
	"An Indirect finding belongs to the GT patch that the changed Pharo callers send to; an impact on the code of a class Pharo removed belongs to the removal, or to the rename, of that class"

	| className |
	anImpact risk = #indirect ifTrue: [ ^ anImpact rootCause ].
	className := self removedClassNameOf: anImpact.
	className ifNil: [ ^ anImpact rootCause ].
	^ ((self table snapshotAt: #new) aliasTargetOf: className)
		ifNil: [ 'removal of ' , className ]
		ifNotNil: [ :aTarget | 'rename ' , className , ' -> ' , aTarget ]
]

{ #category : #initialization }
GtPharoUpgradePortWorkbench >> setReport: anImpactReport trackingFile: aFileReference [
	report := anImpactReport.
	trackingFile := aFileReference.
	versionCode := GtPharoUpgradeVersionCode table: anImpactReport table.
	self readTracking
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> summaryItems [
	^ (self trackingWarning
		ifNil: [ #() ]
		ifNotNil: [ :aString | {'Warning' -> aString} ])
		, {'Upgrade check' -> report verdict.
				'Findings' -> self impacts size.
				'Accepted findings' -> accepted size.
				'Work items (one per root cause)' -> self workItems size}
		, (self phaseGroups
				collect: [ :each | 
					each title
						-> (each workListNote , ', ' , each workListCount printString , ' findings') ])
		, {'Renames' -> self renameItems size.
				'3-way class definitions' -> self threeWayMerges size.
				'New compile problems' -> self newCompileProblems size.
				'Version-specific GT code' -> versionCode items size.
				'New since the recorded run'
					-> (previousRun ifNil: [ 'no recorded run' ] ifNotNil: [ self newImpacts size ]).
				'Resolved since the recorded run'
					-> (previousRun
							ifNil: [ 'no recorded run' ]
							ifNotNil: [ self resolvedFindingIds size ]).
				'Tracking file' -> trackingFile fullName}
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench >> table [
	^ report table
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> threeWayMerges [
	^ ((self impacts
		select: [ :each | each ruleName = #classRedefinition and: [ each row isPresentIn: #new ] ])
		collect: [ :each | GtPharoUpgradeClassMerge row: each row ]) asArray
]

{ #category : #tracking }
GtPharoUpgradePortWorkbench >> tracking [
	"The base labels are those of the recorded run, so a later accept: does not relabel it"

	| bases tracking |
	bases := trackedBases ifNil: [ self currentBases ].
	tracking := Dictionary new
			at: 'oldBase' put: bases first;
			at: 'newBase' put: bases last;
			at: 'accepted' put: accepted;
			yourself.
	previousRun
		ifNotNil: [ tracking at: 'findings' put: previousRun asSortedCollection asArray ].
	^ tracking
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench >> trackingFile [
	^ trackingFile
]

{ #category : #tracking }
GtPharoUpgradePortWorkbench >> trackingWarning [
	"The tracking file holds the run of another base pair: the delta then compares runs of different bases"

	(trackedBases isNil or: [ trackedBases = self currentBases ]) ifTrue: [ ^ nil ].
	^ 'the tracking file holds a run of '
		, (' -> ' join: (trackedBases collect: [ :each | each asString ]))
		, ', this run is ' , (' -> ' join: self currentBases)
]

{ #category : #accessing }
GtPharoUpgradePortWorkbench >> versionCode [
	^ versionCode
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> versionItemsOf: anImpact [
	^ ({anImpact key.
		anImpact relatedKey} reject: [ :each | each isNil ])
		flatCollect: [ :each | versionCode itemsLinkedTo: each ]
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> workItemAt: aRootCause impacts: someImpacts [
	^ GtPharoUpgradeWorkItem
		rootCause: aRootCause
		impacts: someImpacts asArray
		phase: (someImpacts
				inject: self class phaseTitles size
				into: [ :aPhase :each | aPhase min: (self phaseOf: each) ])
		owners: (someImpacts collect: [ :each | self ownerOf: each ]) asSet
				asSortedCollection asArray
		versionItems: (someImpacts flatCollect: [ :each | self versionItemsOf: each ])
				asSet asArray
]

{ #category : #'work list' }
GtPharoUpgradePortWorkbench >> workItems [
	^ workItems ifNil: [ workItems := self computeWorkItems ]
]

{ #category : #views }
GtPharoUpgradePortWorkbench >> workTreeIn: aView title: aTitle priority: aNumber question: aQuestion groups: aBlock [
	^ aView columnedTree
		title: aTitle;
		priority: aNumber;
		question: aQuestion;
		items: aBlock;
		children: [ :each | each workListChildren ];
		column: 'Item' text: [ :each | each workListLabel ];
		column: 'Findings'
			text: [ :each | each workListCount ]
			width: 70;
		column: 'Note' text: [ :each | each workListNote ]
]

{ #category : #tracking }
GtPharoUpgradePortWorkbench >> writeTracking [
	trackingFile parent ensureCreateDirectory.
	trackingFile ensureDelete.
	trackingFile
		writeStreamDo: [ :aStream | STON put: self tracking onStreamPretty: aStream ]
]
