"
I am the Upgrade check: a short summary (the verdict, PASS or FAIL with the counts of the failing risks, and what there is to do), the impacts by risk, the complete Pharo diff, the GT footprint, the key table, the gtPharoPatch status and the upgrade-independent candidate lists: unmarked patches ((a) GT-authored, (b) forks, (c) subclass overrides), removable patches (no-op, and pragma only: the old base method plus gtPharoPatch:), non-version markers, compatibility methods and stale markers. Limits, snapshot errors and timings have their own views. The candidates export as TSV.
Every change, footprint entry, patch status, candidate and impact opens on its source diffs (TGtPharoUpgradeWithSources). The grouping trees open on typed groups (GtPharoUpgradeGroup).
cleanUp deletes the downloaded base images and the cache files of my three images once I am no longer needed; I keep what I computed.
"
Class {
	#name : #GtPharoUpgradeImpactReport,
	#superclass : #Object,
	#instVars : [
		'analyzer',
		'impacts',
		'patchStatuses',
		'candidates',
		'timings'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeImpactReport class >> analyzer: anAnalyzer timings: aDictionary [
	^ self new
		setAnalyzer: anAnalyzer timings: aDictionary;
		compute;
		yourself
]

{ #category : #accessing }
GtPharoUpgradeImpactReport class >> suggestedReportNameFrom: anOldBase to: aNewBase [
	^ (anOldBase isMajorUpgradeTo: aNewBase)
		ifTrue: [ 'Port workbench' ]
		ifFalse: [ 'Upgrade check' ]
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> analyzer [
	^ analyzer
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> candidateFor: anEntry list: aList action: anAction reason: aString [
	^ GtPharoUpgradePragmaCandidate new
		action: anAction;
		list: aList;
		record: anEntry gtRecord;
		baseKey: (anEntry overriddenKey ifNil: [ anEntry baseRecord ifNotNil: [ anEntry key ] ]);
		repositoryName: anEntry repositoryName;
		reason: aString;
		keyTable: self table;
		yourself
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> candidateForEntry: anEntry [
	anEntry isNoOp ifTrue: [ ^ self noOpCandidateFor: anEntry ].
	anEntry isPragmaOnly ifTrue: [ ^ self pragmaOnlyCandidateFor: anEntry ].
	anEntry hasPatchPragma ifTrue: [ ^ nil ].
	^ (self unmarkedListFor: anEntry)
		ifNotNil: [ :aList | 
			(self
				candidateFor: anEntry
				list: aList
				action: #addPragma
				reason: anEntry kind
						, (anEntry overriddenKey ifNil: [ '' ] ifNotNil: [ :k | ' of ' , k ]))
				suggestedArgument: self suggestedPatchArgument;
				yourself ]
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> candidateForMarker: aStatus [
	^ GtPharoUpgradePragmaCandidate new
		action: (self markerActions at: aStatus markerKind);
		list: aStatus markerKind;
		record: aStatus record;
		repositoryName: (self table origin repositoryDescriptionOf: aStatus record packageName);
		reason: 'gtPharoPatch: #' , aStatus record patchArgument
				, ' but no method of the old base is replaced or overridden';
		keyTable: self table;
		yourself
]

{ #category : #views }
GtPharoUpgradeImpactReport >> candidateTreeIn: aView title: aTitle priority: aNumber question: aQuestion lists: someLists hidingFlagged: aBoolean [
	^ (GtPharoUpgradeCandidateGroup
		treeIn: aView
		groups: [ someLists
				collect: [ :aList | 
					aBoolean
						ifTrue: [ self shownCandidatesIn: aList ]
						ifFalse: [ self candidatesIn: aList ] ] ])
		title: aTitle;
		priority: aNumber;
		question: aQuestion;
		yourself
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> candidates [
	^ GtPharoUpgradeCandidateGroup withAll: candidates
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> candidatesIn: aListName [
	^ (self candidates select: [ :each | each list = aListName ])
		title: aListName;
		yourself
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> candidatesTsv [
	^ self candidates tsv
]

{ #category : #'cleaning up' }
GtPharoUpgradeImpactReport >> cleanUp [
	"Deletes the base images ensureDownloaded put in its folders and the cached snapshots and run files of the three images; images placed elsewhere and tracking files stay. I keep what I computed, but a source not fetched yet needs the base image again (ensureDownloaded)"

	^ #(#old #gt #new) flatCollect: [ :aRole | (self imageAt: aRole) cleanUp ]
]

{ #category : #computing }
GtPharoUpgradeImpactReport >> compute [
	"Run 2 fetches the sources the rules compare, the sources the impact views show, and the sources of the patches the pragma-only check compares"

	self time: #changedSources during: [ analyzer ensureSourcesOfChangedMethods ].
	self time: #rules during: [ self computeImpacts ].
	self time: #impactSources during: [ analyzer ensureSourcesOfImpacts ].
	self
		time: #patchStatuses
		during: [ patchStatuses := GtPharoUpgradePatchStatus allIn: self table ].
	self time: #patchSources during: [ self ensureSourcesOfPatches ].
	self time: #candidates during: [ self computeCandidates ]
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> computeCandidates [
	candidates := OrderedCollection new.
	self footprint entries
		do: [ :each | 
			(self candidateForEntry: each)
				ifNotNil: [ :aCandidate | candidates add: aCandidate ] ].
	(patchStatuses select: [ :each | each hasNoOriginal ])
		do: [ :each | candidates add: (self candidateForMarker: each) ].
	candidates
		sort: [ :a :b | a listRank < b listRank or: [ a listRank = b listRank and: [ a key <= b key ] ] ]
]

{ #category : #computing }
GtPharoUpgradeImpactReport >> computeImpacts [
	impacts := analyzer applyRules
			sorted: [ :a :b | 
				a riskRank < b riskRank
					or: [ a riskRank = b riskRank and: [ a key asString <= b key asString ] ] ]
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> diff [
	^ self table diff
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> ensureSourcesOfPatches [
	"Run 2 for the GT methods with gtPharoPatch: that have a method of the old base at their key: the pragma-only check compares them"

	| keys |
	keys := self footprint entries
			select: [ :each | each hasPatchPragma and: [ each baseRecord notNil ] ]
			thenCollect: [ :each | each key ].
	(self imageAt: #old) ensureSourcesForKeys: keys.
	(self imageAt: #gt) ensureSourcesForKeys: keys
]

{ #category : #'upgrade check' }
GtPharoUpgradeImpactReport >> failingImpacts [
	^ (self impacts select: [ :each | each isFailing ])
		title: 'Failing impacts';
		yourself
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> footprint [
	^ self table footprint
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtAllUnmarkedPatchesFor: aView [
	<gtView>
	^ self
		candidateTreeIn: aView
		title: 'Unmarked patches (all)'
		priority: 8
		question: 'Which GT patches of Pharo lack a gtPharoPatch: pragma, including tests and Object overrides?'
		lists: #(#gtAuthored #fork #subclassOverride)
		hidingFlagged: false
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtFootprintFor: aView [
	<gtView>
	^ aView forward
		title: 'GT footprint';
		priority: 5;
		question: 'What does GT change in the old base, by mechanism?';
		object: [ self footprint ];
		view: #gtByKindFor:
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtImpactsByGtElementFor: aView [
	<gtView>
	^ (GtPharoUpgradeImpactGroup treeIn: aView groups: [ self impacts byGtElement ])
		title: 'Impacts by GT element';
		priority: 3;
		question: 'Which GT code or fork is hit by the upgrade, and by which Pharo change?';
		expandAll;
		yourself
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtImpactsFor: aView [
	<gtView>
	^ (GtPharoUpgradeImpactGroup treeIn: aView groups: [ self impacts byRisk ])
		title: 'Impacts by risk';
		priority: 2;
		question: 'Which Pharo changes touch GT, by risk, and why?';
		expandAll;
		yourself
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtKeyTableFor: aView [
	<gtView>
	^ aView forward
		title: 'Key table';
		priority: 11;
		question: 'Which keys did Pharo change, and what does GT have there?';
		object: [ self table ];
		view: #gtChangedRowsFor:
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtLimitsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Limits';
		priority: 14;
		question: 'Which limits did the rules apply, and which selectors did they skip?';
		items: [ analyzer limitDescriptions ];
		column: 'Limit' text: [ :each | each key ];
		column: 'Skipped' text: [ :each | each value ]
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtPackageOriginsFor: aView [
	<gtView>
	^ aView forward
		title: 'Package origins';
		priority: 10;
		question: 'Which GT repositories are GT-authored and which are forks?';
		object: [ self table origin ];
		view: #gtRepositoriesFor:
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtPatchStatusFor: aView [
	<gtView>
	^ (GtPharoUpgradePatchStatusGroup
		treeIn: aView
		groups: [ self patchStatuses byStatus ])
		title: 'gtPharoPatch status';
		priority: 6;
		question: 'What happens in the new Pharo to the methods GT marks with gtPharoPatch:?';
		yourself
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtPharoDiffFor: aView [
	<gtView>
	^ aView forward
		title: 'Pharo diff';
		priority: 4;
		question: 'What did Pharo change between the two bases?';
		object: [ self diff ];
		view: #gtChangesByPackageFor:
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtSnapshotErrorsFor: aView [
	<gtView>
	self snapshotErrors ifEmpty: [ ^ aView empty ].
	^ aView columnedList
		title: 'Snapshot errors';
		priority: 13;
		question: 'Which classes could the snapshot script not read?';
		items: [ self snapshotErrors ];
		column: 'Image'
			text: [ :each | each key ]
			width: 60;
		column: 'Error' text: [ :each | each value ]
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Upgrade check';
		priority: 1;
		question: 'Does the upgrade pass, and what is there to do?';
		items: [ self summaryItems ];
		column: 'Item'
			text: [ :each | each first ]
			width: 140;
		column: 'Value' text: [ :each | each second ];
		send: [ :each | each third ]
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtTimingsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Timings';
		priority: 12;
		question: 'How long did each step of the build take?';
		items: [ timings associations ];
		column: 'Step' text: [ :each | each key ];
		column: 'Duration' text: [ :each | each value printString ]
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtUnmarkedPatchesFor: aView [
	<gtView>
	^ self
		candidateTreeIn: aView
		title: 'Unmarked patches'
		priority: 7
		question: 'Which GT patches of Pharo lack a gtPharoPatch: pragma (tests and Object overrides hidden)?'
		lists: #(#gtAuthored #fork #subclassOverride)
		hidingFlagged: true
]

{ #category : #views }
GtPharoUpgradeImpactReport >> gtUpgradeIndependentFor: aView [
	<gtView>
	^ self
		candidateTreeIn: aView
		title: 'Removable and markers'
		priority: 9
		question: 'Which GT methods patch nothing (no-op, or the old base method plus the pragma), and which gtPharoPatch: pragmas have no original?'
		lists: #(#noOp #pragmaOnly #staleMarker #compatibility #nonVersionMarker)
		hidingFlagged: false
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> imageAt: aRole [
	^ analyzer imageAt: aRole
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> impacts [
	^ GtPharoUpgradeImpactGroup withAll: impacts
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> impactsOfRisk: aRisk [
	^ (self impacts select: [ :each | each risk = aRisk ])
		title: aRisk;
		yourself
]

{ #category : #'upgrade check' }
GtPharoUpgradeImpactReport >> isPassed [
	^ self failingImpacts isEmpty
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> isUnchangedByUpgrade: anEntry [
	^ (self table methodRowAt: anEntry key) is: #gt sameAs: #new
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> markerActions [
	^ Dictionary new
		at: #staleMarker put: #review;
		at: #compatibility put: #keep;
		at: #nonVersionMarker put: #none;
		yourself
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> noOpCandidateFor: anEntry [
	(self isUnchangedByUpgrade: anEntry) ifFalse: [ ^ nil ].
	^ self
		candidateFor: anEntry
		list: #noOp
		action: #removeGtMethod
		reason: 'The GT method has the source of the old and the new base: it patches nothing'
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> patchStatuses [
	^ GtPharoUpgradePatchStatusGroup withAll: patchStatuses
]

{ #category : #workbench }
GtPharoUpgradeImpactReport >> portWorkbench [
	^ GtPharoUpgradePortWorkbench
		report: self
		trackingFile: (self imageAt: #new) runFolder / 'port-workbench.ston'
]

{ #category : #workbench }
GtPharoUpgradeImpactReport >> portWorkbenchTrackedIn: aFileReference [
	^ GtPharoUpgradePortWorkbench report: self trackingFile: aFileReference
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> pragmaOnlyCandidateFor: anEntry [
	^ self
		candidateFor: anEntry
		list: #pragmaOnly
		action: #removeGtMethod
		reason: 'The GT method is the old base method plus <gtPharoPatch: #'
				, anEntry patchArgument
				, '> (comments and formatting aside): it patches nothing'
]

{ #category : #printing }
GtPharoUpgradeImpactReport >> printOn: aStream [
	aStream
		nextPutAll: 'Upgrade check ';
		print: (self imageAt: #old);
		nextPutAll: ' -> ';
		print: (self imageAt: #new);
		nextPutAll: ': ';
		nextPutAll: self verdict
]

{ #category : #views }
GtPharoUpgradeImpactReport >> removablePatches [
	^ (self candidates select: [ :each | #(#noOp #pragmaOnly) includes: each list ])
		title: 'Removable patches';
		yourself
]

{ #category : #initialization }
GtPharoUpgradeImpactReport >> setAnalyzer: anAnalyzer timings: aDictionary [
	analyzer := anAnalyzer.
	timings := aDictionary
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> shownCandidatesIn: aListName [
	^ (self candidatesIn: aListName) reject: [ :each | each isHiddenByDefault ]
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> snapshotErrors [
	^ #(#old #gt #new)
		flatCollect: [ :aRole | (self table snapshotAt: aRole) errors collect: [ :each | aRole -> each ] ]
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> suggestedPatchArgument [
	^ #Pharo
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> suggestedReportName [
	^ self class
		suggestedReportNameFrom: (self imageAt: #old)
		to: (self imageAt: #new)
]

{ #category : #views }
GtPharoUpgradeImpactReport >> summaryItems [
	"Each item: label, value text, and the object the item opens"

	| failing real items |
	failing := self failingImpacts.
	real := self diff changes select: [ :each | each isReal ].
	items := OrderedCollection new.
	items
		add: {'Verdict'.
				self verdict.
				failing};
		add: {'Bases'.
				(self imageAt: #old) label , ' -> ' , (self imageAt: #new) label.
				self table images};
		add: {'Impacts'.
				failing size printString , ' failing, '
					, (impacts size - failing size) printString , ' to review'.
				self impacts};
		add: {'Pharo changes'.
				real size printString , ' real, '
					, (self diff changes size - real size) printString
					, ' formatting or package only'.
				self diff};
		add: {'Unmarked patches'.
				self unmarkedPatches size printString , ' without gtPharoPatch:'.
				self unmarkedPatches};
		add: {'Removable patches'.
				self removablePatches size printString
					, ' patch nothing (no-op, or only the pragma added)'.
				self removablePatches}.
	self snapshotErrors
		ifNotEmpty: [ :someErrors | 
			items
				add: {'Snapshot errors'.
						someErrors size printString.
						someErrors} ].
	self suggestedReportName = 'Port workbench'
		ifTrue: [ items
				add: {'Major upgrade'.
						'Work in the Port workbench (portWorkbenchTrackedIn:)'.
						self} ].
	^ items
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> table [
	^ analyzer table
]

{ #category : #computing }
GtPharoUpgradeImpactReport >> time: aName during: aBlock [
	timings at: aName put: aBlock timeToRun
]

{ #category : #accessing }
GtPharoUpgradeImpactReport >> timings [
	^ timings
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> unmarkedListFor: anEntry [
	(#(#replacement #subclassOverride) includes: anEntry kind)
		ifTrue: [ anEntry origin = #fork ifTrue: [ ^ #fork ].
			^ anEntry kind = #replacement
				ifTrue: [ #gtAuthored ]
				ifFalse: [ #subclassOverride ] ].
	(#(#inPlaceModification #inPlaceAddition) includes: anEntry kind)
		ifTrue: [ ^ #gtAuthored ].
	(anEntry kind = #replacedPackageMethod
		and: [ anEntry baseRecord notNil and: [ anEntry isChangedFromBase ] ])
		ifTrue: [ ^ #fork ].
	^ nil
]

{ #category : #views }
GtPharoUpgradeImpactReport >> unmarkedPatches [
	^ (self candidates
		select: [ :each | 
			(#(#gtAuthored #fork #subclassOverride) includes: each list)
				and: [ each isHiddenByDefault not ] ])
		title: 'Unmarked patches';
		yourself
]

{ #category : #'upgrade check' }
GtPharoUpgradeImpactReport >> verdict [
	| failing counts |
	self isPassed ifTrue: [ ^ 'PASS' ].
	failing := self failingImpacts.
	counts := GtPharoUpgradeImpact failingRisks
			collect: [ :aRisk | aRisk -> (failing count: [ :each | each risk = aRisk ]) ].
	^ 'FAIL: '
		, (', '
				join: (counts
						select: [ :each | each value > 0 ]
						thenCollect: [ :each | each key , ' ' , each value printString ]))
]

{ #category : #candidates }
GtPharoUpgradeImpactReport >> writeCandidatesTo: aFileReference [
	| file |
	file := aFileReference asFileReference.
	file parent ensureCreateDirectory.
	file ensureDelete.
	file writeStreamDo: [ :aStream | aStream nextPutAll: self candidatesTsv ].
	^ file
]
