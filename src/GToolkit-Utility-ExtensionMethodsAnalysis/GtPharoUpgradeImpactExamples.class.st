"
Fast examples on small in-memory snapshots: one per footprint kind and impact rule, with edge cases.
"
Class {
	#name : #GtPharoUpgradeImpactExamples,
	#superclass : #Object,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-Examples'
}

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> aRuleCanBeAdded [
	<gtExample>
	| report |
	report := self brokenByRemovedSentMethodBuilder
			analyzerSetup: [ :anAnalyzer | anAnalyzer addRule: GtPharoUpgradeExampleRemovalRule ];
			build.
	self
		assert: report analyzer rules size
		equals: report analyzer defaultRuleClasses size + 1.
	self
		assert: (self impactsOf: report)
		equals: {#(#broken #senderOfRemoved 'Base>>#foo' 'Base>>#user').
				#(#drift #removal 'Base>>#foo' nil)} asSet.
	^ report
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> accessorsAnswerTitledGroups [
	"The report's accessors answer groups of the item type, titled by what selects them"

	<gtExample>
	| report |
	report := self allRisksReport.
	self assert: report impacts class equals: GtPharoUpgradeImpactGroup.
	self assert: report failingImpacts class equals: GtPharoUpgradeImpactGroup.
	self assert: (report impactsOfRisk: #broken) title equals: 'broken'.
	self assert: report candidates class equals: GtPharoUpgradeCandidateGroup.
	self assert: report candidates title equals: 'Candidates'.
	self assert: (report candidatesIn: #gtAuthored) title equals: 'gtAuthored'.
	self assert: report unmarkedPatches class equals: GtPharoUpgradeCandidateGroup.
	self assert: report removablePatches class equals: GtPharoUpgradeCandidateGroup.
	self assert: report patchStatuses class equals: GtPharoUpgradePatchStatusGroup.
	self assert: report diff changes class equals: GtPharoUpgradeChangeGroup.
	self
		assert: report footprint entries class
		equals: GtPharoUpgradeFootprintGroup.
	self
		assert: (report footprint entriesOfKind: #replacement) title
		equals: 'replacement'.
	^ report candidates
]

{ #category : #fixtures }
GtPharoUpgradeImpactExamples >> addCoreTo: aFixture [
	aFixture
		class: #Object
		superclass: nil
		package: 'Kernel'.
	aFixture method: 'Object>>#=' source: '= anObject ^ self == anObject'.
	aFixture
		class: #Base
		superclass: #Object
		slots: '#a'
		package: 'Kernel'
		traits: '{}'.
	aFixture
		class: #Sub
		superclass: #Base
		package: 'Kernel'.
	aFixture trait: #TBase package: 'Kernel'.
	aFixture
		class: #Traited
		superclass: #Object
		slots: ''
		package: 'Kernel'
		traits: 'TBase'.
	aFixture
		class: #Zn
		superclass: #Object
		package: 'Zinc-HTTP'.
	aFixture method: 'Zn>>#put' source: 'put ^ 1'
]

{ #category : #'examples - upgrade check' }
GtPharoUpgradeImpactExamples >> allRisksReport [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | 
					#('foo' 'gone' 'bar' 'helper' 'back' 'old')
						do: [ :each | f method: 'Base>>#' , each source: each , ' ^ 1' ].
					f method: 'Base>>#caller' source: 'caller ^ 1'.
					f method: 'Base>>#moved' source: 'moved ^ 0'.
					f method: 'Sub>>#moved' source: 'moved ^ 1'.
					f
						class: #OldName
						superclass: #Object
						package: 'Kernel'.
					f
						method: 'Zn>>#get'
						source: 'get ^ 1'
						package: 'Zinc-HTTP' ]
				new: [ :f | 
					#('foo' 'bar' 'back')
						do: [ :each | f method: 'Base>>#' , each source: each , ' ^ 2' ].
					f remove: 'Base>>#gone'.
					f remove: 'Sub>>#moved'.
					f
						method: 'Base>>#old'
						source: 'old ^ 1'
						package: 'Deprecated14'.
					f remove: #OldName.
					f
						class: #NewName
						superclass: #Object
						package: 'Kernel'.
					f method: 'NewName>>#gtExt' source: 'gtExt ^ 1'.
					f alias: #OldName to: #NewName.
					f method: 'Base>>#caller' source: 'caller ^ self helper'.
					f method: 'Base>>#hook' source: 'hook ^ 1'.
					f method: 'Sub>>#ext' source: 'ext ^ 1'.
					f
						method: 'Zn>>#get'
						source: 'get ^ 2'
						package: 'Zinc-HTTP'.
					f
						method: 'Zn>>#newApi'
						source: 'newApi ^ 1'
						package: 'Zinc-HTTP'.
					f
						compileResults: {{'Base'.
									'0'.
									'foo'.
									'ok'.
									#().
									#('goneEverywhere').
									#().
									#()}} ]
				gt: [ :f | 
					#('foo' 'helper' 'ext' 'old')
						do: [ :each | 
							f
								method: 'Base>>#' , each
								source: each , ' ^ 3'
								package: 'Gt-Core' ].
					f
						method: 'Base>>#back'
						source: 'back ^ 2'
						package: 'Gt-Core'.
					#('gone' 'bar' 'hook' 'moved')
						do: [ :each | 
							f
								method: 'Sub>>#' , each
								source: each , ' ^ 3'
								package: 'Gt-Core' ].
					f
						method: 'OldName>>#gtExt'
						source: 'gtExt ^ 3'
						package: 'Gt-Core'.
					f
						method: 'OldName>>#gtMerged'
						source: 'gtMerged ^ 3'
						package: 'Gt-Core' ])
		equal: {#(#conflict #replacement 'Base>>#foo' nil).
				#(#lostChange #keptOld 'Zn>>#get' nil).
				#(#lostAddition #lostAddition 'Zn>>#newApi' nil).
				#(#broken #overrideOfRemoved 'Base>>#gone' 'Sub>>#gone').
				#(#broken #unknownSelector 'Base>>#foo' nil 'goneEverywhere').
				#(#renamed #overwritesTargetMethod #OldName 'OldName>>#gtExt').
				#(#renamed #mergesIntoTarget #OldName 'OldName>>#gtMerged').
				#(#inheritedNow #patchNowInherits 'Sub>>#moved' nil).
				#(#shadowing #newOverride 'Base>>#hook' 'Sub>>#hook').
				#(#shadowing #shadowedExtension 'Sub>>#ext' 'Base>>#ext').
				#(#drift #overrideOfModified 'Base>>#bar' 'Sub>>#bar').
				#(#deprecated #patchOfDeprecated 'Base>>#old' nil).
				#(#indirect #indirect 'Base>>#caller' 'Base>>#helper').
				#(#backport #backport 'Base>>#back' nil)}
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> assertGroupViewsBuildOn: aGroup [
	(aGroup class allSelectors
		select: [ :aSelector | 
			| method |
			method := aGroup class lookupSelector: aSelector.
			(method hasPragmaNamed: #gtView)
				and: [ method methodClass includesBehavior: GtPharoUpgradeGroup ] ])
		do: [ :aSelector | 
			| view |
			view := aGroup perform: aSelector with: GtPhlowEmptyView new.
			(view respondsTo: #itemsBuilder)
				ifTrue: [ self assert: view itemsBuilder value notEmpty ] ]
]

{ #category : #fixtures }
GtPharoUpgradeImpactExamples >> assertImpactsOf: aReport equal: someIdentities [
	self assert: (self impactsOf: aReport) equals: someIdentities asSet.
	^ aReport
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> assertItemColumnsEvaluateOn: aGroup [
	| columns |
	columns := aGroup class itemColumns.
	aGroup
		do: [ :each | 
			columns
				withIndexDo: [ :aColumn :anIndex | 
					self
						assert: (aGroup class
								textOf: each
								in: aColumn
								isFirst: anIndex = 1) notNil ] ].
	self
		assert: (aGroup class
				textOf: aGroup
				in: columns first
				isFirst: true)
		equals: aGroup label.
	self
		assert: (aGroup class
				textOf: aGroup
				in: columns last
				isFirst: false)
		equals: ''
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> assertTree: aTree hasGroupNodesOf: aGroupClass [
	| nodes |
	nodes := aTree itemsBuilder value.
	self assert: nodes notEmpty.
	nodes
		do: [ :aGroup | 
			self assert: aGroup class equals: aGroupClass.
			self assert: (aTree childrenBuilder value: aGroup) equals: aGroup items.
			aGroup
				ifNotEmpty: [ self assert: (aTree childrenBuilder value: aGroup items first) isEmpty ] ]
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> backportIsNotAConflict [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#foo' source: 'foo ^ 1' ]
				new: [ :f | f method: 'Base>>#foo' source: 'foo ^ 2' ]
				gt: [ :f | 
					f
						method: 'Base>>#foo'
						source: 'foo ^ 2'
						package: 'Gt-Core' ])
		equal: {#(#backport #backport 'Base>>#foo' nil)}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> brokenByNameClash [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f |  ]
				new: [ :f | 
					f
						class: #GtThing
						superclass: #Object
						package: 'Kernel' ]
				gt: [ :f | 
					f
						class: #GtThing
						superclass: #Object
						package: 'Gt-Core' ])
		equal: {#(#broken #nameClash #GtThing nil)}
]

{ #category : #'examples - broken' }
GtPharoUpgradeImpactExamples >> brokenByReferenceToRemovedSlot [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f |  ]
				new: [ :f | 
					f
						class: #Base
						superclass: #Object
						slots: '#b'
						package: 'Kernel'
						traits: '{}' ]
				gt: [ :f | 
					f
						method: 'Base>>#gtExt'
						source: 'gtExt ^ a'
						package: 'Gt-Core'.
					f
						method: 'Base>>#gtOther'
						source: 'gtOther | a | ^ a'
						package: 'Gt-Core'.
					f
						class: #GtSub
						superclass: #Base
						package: 'Gt-Core'.
					f
						method: 'GtSub>>#useA'
						source: 'useA ^ [ a ] value'
						package: 'Gt-Core' ])
		equal: {#(#broken #referenceToRemovedSlot #Base 'Base>>#gtExt').
				#(#broken #referenceToRemovedSlot #Base 'GtSub>>#useA')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> brokenByRemovedClass [
	"GtKeptSub inherits from Gone through Kept, which the new base keeps on another superclass: it is not impacted"

	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | 
					f
						class: #Gone
						superclass: #Object
						package: 'Kernel'.
					f
						class: #Kept
						superclass: #Gone
						package: 'Kernel' ]
				new: [ :f | 
					f remove: #Gone.
					f
						class: #Kept
						superclass: #Object
						package: 'Kernel' ]
				gt: [ :f | 
					f
						method: 'Gone>>#gtExt'
						source: 'gtExt ^ 1'
						package: 'Gt-Core'.
					f
						class: #GtGoneSub
						superclass: #Gone
						package: 'Gt-Core'.
					f
						class: #GtGoneSubSub
						superclass: #GtGoneSub
						package: 'Gt-Core'.
					f
						class: #GtKeptSub
						superclass: #Kept
						package: 'Gt-Core'.
					f
						method: 'Base>>#useGone'
						source: 'useGone ^ [ Gone new ] value'
						package: 'Gt-Core' ])
		equal: {#(#broken #extensionOfRemovedClass #Gone 'Gone>>#gtExt').
				#(#broken #subclassOfRemovedClass #Gone #GtGoneSub).
				#(#broken #subclassOfRemovedClass #Gone #GtGoneSubSub).
				#(#broken #referenceToRemovedClass #Gone 'Base>>#useGone')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> brokenByRemovedOverriddenMethod [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#foo' source: 'foo ^ 1' ]
				new: [ :f | f remove: 'Base>>#foo' ]
				gt: [ :f | 
					f
						method: 'Sub>>#foo'
						source: 'foo ^ 2'
						package: 'Gt-Core' ])
		equal: {#(#broken #overrideOfRemoved 'Base>>#foo' 'Sub>>#foo')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> brokenByRemovedSentMethod [
	"The root cause is the missing selector, as for a compile problem on it"

	<gtExample>
	| report |
	report := self
			assertImpactsOf: self brokenByRemovedSentMethodBuilder build
			equal: {#(#broken #senderOfRemoved 'Base>>#foo' 'Base>>#user')}.
	self assert: report impacts first rootCause equals: 'missing selector foo'.
	^ report
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> brokenByRemovedSentMethodBuilder [
	^ self
		builderOld: [ :f | f method: 'Base>>#foo' source: 'foo ^ 1' ]
		new: [ :f | f remove: 'Base>>#foo' ]
		gt: [ :f | 
			f
				method: 'Base>>#user'
				source: 'user ^ self foo'
				package: 'Gt-Core' ]
]

{ #category : #'examples - broken' }
GtPharoUpgradeImpactExamples >> brokenBySelfSendOfRemovedMethod [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | 
					f method: 'Base>>#foo' source: 'foo ^ 1'.
					f method: 'Traited>>#foo' source: 'foo ^ 1' ]
				new: [ :f | f remove: 'Base>>#foo' ]
				gt: [ :f | 
					f
						method: 'Sub>>#user'
						source: 'user ^ self foo'
						package: 'Gt-Core'.
					f
						method: 'Base>>#other'
						source: 'other ^ Traited new foo'
						package: 'Gt-Core' ])
		equal: {#(#broken #selfSendOfRemoved 'Base>>#foo' 'Sub>>#user')}
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> brokenCountsEachSenderOnceAndKeepsSlotsMovedUp [
	"Pharo removes gone2 from Base and Sub: GT's sender is one finding, on the first removed implementor. Pharo moves the slot moved from Mid up to Base, where Mid still inherits it, and really removes gone"

	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | 
					f method: 'Base>>#gone2' source: 'gone2 ^ 1'.
					f method: 'Sub>>#gone2' source: 'gone2 ^ 2'.
					f
						class: #Mid
						superclass: #Base
						slots: '#moved #gone'
						package: 'Kernel'
						traits: '{}' ]
				new: [ :f | 
					f remove: 'Base>>#gone2'.
					f remove: 'Sub>>#gone2'.
					f
						class: #Base
						superclass: #Object
						slots: '#a #moved'
						package: 'Kernel'
						traits: '{}'.
					f
						class: #Mid
						superclass: #Base
						slots: ''
						package: 'Kernel'
						traits: '{}' ]
				gt: [ :f | 
					f
						method: 'Base>>#gtSend'
						source: 'gtSend ^ self gone2'
						package: 'Gt-Core'.
					f
						method: 'Mid>>#gtUseMoved'
						source: 'gtUseMoved ^ moved'
						package: 'Gt-Core'.
					f
						method: 'Mid>>#gtUseGone'
						source: 'gtUseGone ^ gone'
						package: 'Gt-Core' ])
		equal: {#(#broken #senderOfRemoved 'Base>>#gone2' 'Base>>#gtSend').
				#(#broken #referenceToRemovedSlot #Mid 'Mid>>#gtUseGone')}
]

{ #category : #fixtures }
GtPharoUpgradeImpactExamples >> builderOld: anOldBlock new: aNewBlock gt: aGtBlock [
	"The new base and the GT image both start from the old base"

	^ GtPharoUpgradeImpactReportBuilder new
		oldBase: (self imageLabeled: 'old base' with: {anOldBlock});
		newBase: (self
				imageLabeled: 'new base'
				with: {anOldBlock.
						aNewBlock});
		gtImage: (self
				imageLabeled: 'GT image'
				with: {anOldBlock.
						aGtBlock});
		origin: self origin;
		yourself
]

{ #category : #'examples - reports' }
GtPharoUpgradeImpactExamples >> builderSuggestsAReportFromTheMajorVersion [
	<gtExample>
	| minor major |
	minor := GtPharoUpgradeImpactReportBuilder new
			oldBase: (GtPharoUpgradeBaseImage
					major: 13
					build: 750
					sha: '81f614957c');
			newBase: (GtPharoUpgradeBaseImage
					major: 13
					build: 754
					sha: '27069241a2');
			yourself.
	major := GtPharoUpgradeImpactReportBuilder new
			oldBase: (GtPharoUpgradeBaseImage
					major: 13
					build: 750
					sha: '81f614957c');
			newBase: (GtPharoUpgradeBaseImage
					major: 14
					build: 800
					sha: 'c7eaacf0db');
			yourself.
	self assert: minor suggestedReportName equals: 'Upgrade check'.
	self assert: major suggestedReportName equals: 'Port workbench'.
	self
		assert: (self allRisksReport summaryItems
				noneSatisfy: [ :each | each first = 'Major upgrade' ]).
	^ major
]

{ #category : #'examples - candidates' }
GtPharoUpgradeImpactExamples >> candidatesAsTsvWithAnEditedArgument [
	<gtExample>
	| report lines |
	report := self candidatesReport.
	(report candidatesIn: #fork) first suggestedArgument: #Pharo13.
	lines := report candidatesTsv lines.
	self assert: lines size equals: report candidates size + 1.
	self
		assert: (lines first splitOn: Character tab) asArray
		equals: GtPharoUpgradePragmaCandidate tsvColumns.
	self
		assert: ((lines detect: [ :each | each includesSubstring: 'Zn>>#put' ])
				splitOn: Character tab) asArray
		equals: #('addPragma' 'fork' 'Zn>>#put' 'Zinc-HTTP' 'feenkcom/zinc' 'Pharo13' '' 'Zn>>#put' 'false' 'false' 'replacedPackageMethod').
	^ lines
]

{ #category : #'examples - candidates' }
GtPharoUpgradeImpactExamples >> candidatesReport [
	<gtExample>
	^ self
		reportOld: [ :f | 
			f method: 'Base>>#foo' source: 'foo ^ 1'.
			f method: 'Base>>#testIt' source: 'testIt ^ 1' ]
		new: [ :f |  ]
		gt: [ :f | 
			f
				method: 'Base>>#foo'
				source: 'foo ^ 2'
				package: 'Gt-Core'.
			f
				method: 'Object>>#='
				source: '= anObject ^ false'
				package: 'Gt-Core'.
			f
				method: 'Base>>#='
				source: '= anObject ^ true'
				package: 'Kernel'.
			f
				method: 'Base>>#testIt'
				source: 'testIt ^ 2'
				package: 'Gt-Tests'.
			f
				method: 'Zn>>#put'
				source: 'put ^ 2'
				package: 'Zinc-HTTP'.
			f
				method: 'Sub>>#foo'
				source: 'foo ^ 3'
				package: 'Gt-Core' ]
]

{ #category : #'examples - report' }
GtPharoUpgradeImpactExamples >> cleanUpKeepsTheReportUsable [
	"A report of in-memory images has no files to remove; after cleanUp the report still answers what it computed"

	<gtExample>
	| report verdict |
	report := self allRisksReport.
	verdict := report verdict.
	self assert: report cleanUp isEmpty.
	self assert: report verdict equals: verdict.
	self assert: report impacts notEmpty.
	^ report
]

{ #category : #'examples - code query' }
GtPharoUpgradeImpactExamples >> codeQueryFindsReferencesInsideBlocks [
	<gtExample>
	| method query |
	method := OpalCompiler new
			class: Object;
			source: 'inBlock ^ #(1) collect: [ :each | Point x: each y: each ]';
			compile.
	query := GtPharoUpgradeCodeQuery
			forCompiledMethods: {'Object>>#inBlock' -> method} asDictionary.
	self assert: (query referencesTo: #Point) asArray equals: #('Object>>#inBlock').
	self assert: (query sendersOf: #x:y:) asArray equals: #('Object>>#inBlock').
	^ query
]

{ #category : #'examples - code query' }
GtPharoUpgradeImpactExamples >> codeQueryFromSources [
	<gtExample>
	| query |
	query := GtPharoUpgradeCodeQuery
			forSources: {'A>>#a' -> 'a ^ self foo'.
					'B>>#b' -> 'b ^ super foo + 1'.
					'C>>#c' -> 'c ^ Gone new'} asDictionary.
	self assert: (query sendersOf: #foo) asSet equals: #('A>>#a' 'B>>#b') asSet.
	self assert: (query superSendersOf: #foo) asSet equals: #('B>>#b') asSet.
	self assert: (query referencesTo: #Gone) asSet equals: #('C>>#c') asSet.
	^ query
]

{ #category : #'examples - compile check' }
GtPharoUpgradeImpactExamples >> compileCheckReportsOnlyNewProblems [
	"gtRenamedSelector is GT-provided: GT extends RBThing, which the new base keeps as an alias of ReThing. GT's methods on RBThing are compiled on ReThing in the new base, and their problems are keyed by GT's method"

	<gtExample>
	| report check |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f
							class: #RBThing
							superclass: #Object
							package: 'Kernel'.
						f
							compileResults: {{'Base'.
										'0'.
										'gtB'.
										'syntaxError'.
										#().
										#().
										#().
										#()}} ]
					new: [ :f | 
						f remove: #RBThing.
						f
							class: #ReThing
							superclass: #Object
							package: 'Kernel'.
						f alias: #RBThing to: #ReThing.
						f
							compileResults: {{'Base'.
										'0'.
										'gtA'.
										'ok'.
										#('GtProvided' 'Missing').
										#('gtProvidedSelector' 'missingSelector' 'gtRenamedSelector').
										#('gtSelfSelector' 'missingSelfSelector').
										#()}.
									{'Base'.
										'0'.
										'gtB'.
										'syntaxError'.
										#().
										#().
										#().
										#()}.
									{'ReThing'.
										'0'.
										'gtRenamedSelector'.
										'ok'.
										#().
										#('missingOnTarget').
										#().
										#()}} ]
					gt: [ :f | 
						#('gtA' 'gtB' 'gtSelfSelector')
							do: [ :each | 
								f
									method: 'Base>>#' , each
									source: each , ' ^ 1'
									package: 'Gt-Core' ].
						f
							method: 'Object>>#gtProvidedSelector'
							source: 'gtProvidedSelector ^ 1'
							package: 'Gt-Core'.
						f
							method: 'RBThing>>#gtRenamedSelector'
							source: 'gtRenamedSelector ^ 1'
							package: 'Gt-Core'.
						f
							class: #GtProvided
							superclass: #Object
							package: 'Gt-Core' ])
			equal: {#(#broken #undeclared 'Base>>#gtA' nil 'Missing').
					#(#broken #unknownSelector 'Base>>#gtA' nil 'missingSelector').
					#(#broken #selfSendNotUnderstood 'Base>>#gtA' nil 'missingSelfSelector').
					#(#broken #unknownSelector 'RBThing>>#gtRenamedSelector' nil 'missingOnTarget').
					#(#renamed #mergesIntoTarget #RBThing 'RBThing>>#gtRenamedSelector')}.
	check := report table compileCheck.
	self
		assert: (((check requestFor: #new) at: 'methods') collect: [ :each | each first: 3 ])
				asArray
		equals: #(#('Base' '0' 'gtA') #('Base' '0' 'gtB') #('Base' '0' 'gtSelfSelector') #('Object' '0' 'gtProvidedSelector') #('ReThing' '0' 'gtRenamedSelector')).
	self
		assert: (check preExistingProblems collect: [ :each | each identity ]) asArray
		equals: {{'Base>>#gtB'.
					#syntaxError.
					'syntaxError'}}.
	self
		assert: (check newProblems collect: [ :each | each rootCause ]) asSet
		equals: #('undeclared Missing' 'missing selector missingSelector' 'send of missingSelfSelector not understood' 'missing selector missingOnTarget')
				asSet.
	self
		assert: (report impacts detect: [ :each | each ruleName = #selfSendNotUnderstood ])
				rootCause
		equals: 'missing selector missingSelfSelector'.
	^ check
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> conflictOnClassRedefinition [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f |  ]
				new: [ :f | 
					f
						class: #Base
						superclass: #Object
						slots: '#a #b'
						package: 'Kernel'
						traits: '{}' ]
				gt: [ :f | 
					f
						class: #Base
						superclass: #Object
						slots: '#a #gtSlot'
						package: 'Kernel'
						traits: '{}' ])
		equal: {#(#conflict #classRedefinition #Base nil)}
]

{ #category : #'examples - conflict' }
GtPharoUpgradeImpactExamples >> conflictOnClassRedefinitionShowsThreeWay [
	<gtExample>
	| report merge |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f
							class: #Session
							superclass: #Object
							slots: '#manager #properties'
							package: 'Kernel'
							traits: '{}' ]
					new: [ :f | 
						f
							class: #Session
							superclass: #Object
							slots: '#manager'
							package: 'Kernel'
							traits: '{}' ]
					gt: [ :f | 
						f
							class: #Session
							superclass: #Object
							slots: '#manager #properties #id'
							package: 'Kernel'
							traits: '{}' ])
			equal: {#(#conflict #classRedefinition #Session nil)}.
	merge := GtPharoUpgradeClassMerge row: (report table classRowAt: #Session).
	self assert: merge hasSlotConflict.
	self
		assert: ((merge changesAt: #instanceSlotNames) associations
				select: [ :each | each value notEmpty ]) asArray
		equals: {'Pharo removes' -> #('properties').
				'GT adds' -> #('id').
				'GT keeps what Pharo removes' -> #('properties')}.
	self
		assert: merge description
		equals: 'Pharo removes slot properties; GT adds slot id; GT keeps slot properties, which Pharo removes'.
	self
		assert: (report impacts first reason
				includesSubstring: 'GT keeps slot properties, which Pharo removes').
	^ merge
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> conflictOnInPlaceModification [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#bar' source: 'bar ^ 1' ]
				new: [ :f | f method: 'Base>>#bar' source: 'bar ^ 2' ]
				gt: [ :f | f method: 'Base>>#bar' source: 'bar ^ 3' ])
		equal: {#(#conflict #inPlaceModification 'Base>>#bar' nil)}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> conflictOnRemovedMethod [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#foo' source: 'foo ^ 1' ]
				new: [ :f | f remove: 'Base>>#foo' ]
				gt: [ :f | 
					f
						method: 'Base>>#foo'
						source: 'foo ^ 3'
						package: 'Gt-Core' ])
		equal: {#(#conflict #replacement 'Base>>#foo' nil)}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> conflictOnReplacement [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#foo' source: 'foo ^ 1' ]
				new: [ :f | f method: 'Base>>#foo' source: 'foo ^ 2' ]
				gt: [ :f | 
					f
						method: 'Base>>#foo'
						source: 'foo ^ 3'
						package: 'Gt-Core' ])
		equal: {#(#conflict #replacement 'Base>>#foo' nil)}
]

{ #category : #'examples - deprecated' }
GtPharoUpgradeImpactExamples >> deprecatedSelectorSentByGt [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#old' source: 'old ^ 1' ]
				new: [ :f | 
					f
						method: 'Base>>#old'
						source: 'old ^ 1'
						package: 'Deprecated14' ]
				gt: [ :f | 
					f
						method: 'Base>>#callsOld'
						source: 'callsOld ^ self old'
						package: 'Gt-Core' ])
		equal: {#(#deprecated #sendOfDeprecated 'Base>>#old' 'Base>>#callsOld')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> driftOverride [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#foo' source: 'foo ^ 1' ]
				new: [ :f | f method: 'Base>>#foo' source: 'foo ^ 2' ]
				gt: [ :f | 
					f
						method: 'Sub>>#foo'
						source: 'foo ^ 3'
						package: 'Gt-Core' ])
		equal: {#(#drift #overrideOfModified 'Base>>#foo' 'Sub>>#foo')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> driftOverrideOnTheClassSide [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base class>>#make' source: 'make ^ self new' ]
				new: [ :f | f method: 'Base class>>#make' source: 'make ^ self basicNew' ]
				gt: [ :f | 
					f
						method: 'Sub class>>#make'
						source: 'make ^ 3'
						package: 'Gt-Core' ])
		equal: {#(#drift #overrideOfModified 'Base class>>#make' 'Sub class>>#make')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> driftOverrideThroughATrait [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'TBase>>#tm' source: 'tm ^ 0' ]
				new: [ :f | f method: 'TBase>>#tm' source: 'tm ^ 1' ]
				gt: [ :f | 
					f
						method: 'Traited>>#tm'
						source: 'tm ^ 2'
						package: 'Gt-Core' ])
		equal: {#(#drift #overrideOfModified 'TBase>>#tm' 'Traited>>#tm')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> driftSuperSend [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#foo' source: 'foo ^ 1' ]
				new: [ :f | f method: 'Base>>#foo' source: 'foo ^ 2' ]
				gt: [ :f | 
					f
						class: #GtThing
						superclass: #Base
						package: 'Gt-Core'.
					f
						method: 'GtThing>>#other'
						source: 'other ^ super foo + 1'
						package: 'Gt-Core' ])
		equal: {#(#drift #superSendToModified 'Base>>#foo' 'GtThing>>#other')}
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> filtersKeepGroupClassAndTitle [
	"select:, reject: and sorted: answer a group of the same class with the same title"

	<gtExample>
	| gtAuthored |
	gtAuthored := self allRisksReport candidatesIn: #gtAuthored.
	{gtAuthored select: [ :each | false ].
		gtAuthored reject: [ :each | true ].
		gtAuthored sorted: [ :a :b | a key >= b key ]}
		do: [ :each | 
			self assert: each title equals: 'gtAuthored'.
			self assert: each class equals: GtPharoUpgradeCandidateGroup ].
	^ gtAuthored
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintAddedToBaseClass [
	<gtExample>
	| report |
	report := self footprintReport.
	self
		assert: (self keysOfKind: #addedToBaseClass in: report)
		equals: #('Base>>#gtView') asSet.
	self assert: (report footprint entriesAt: 'GtThing>>#foo') isEmpty.
	^ report footprint entriesOfKind: #addedToBaseClass
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintClassRedefinition [
	<gtExample>
	| entries |
	entries := self footprintReport footprint entriesOfKind: #classRedefinition.
	self assert: (entries collect: [ :each | each key ]) asArray equals: #(#Base).
	self assert: entries first gtRecord instanceSlots equals: '#a #gtSlot'.
	^ entries
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintInPlaceAddition [
	<gtExample>
	| footprint |
	footprint := self footprintReport footprint.
	self
		assert: (self keysOfKind: #inPlaceAddition in: self footprintReport)
		equals: #('Base>>#added') asSet.
	self assert: (footprint entriesAt: 'Base>>#added') first isOverride not.
	^ footprint entriesOfKind: #inPlaceAddition
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintInPlaceModification [
	<gtExample>
	| footprint |
	footprint := self footprintReport footprint.
	self
		assert: (self keysOfKind: #inPlaceModification in: self footprintReport)
		equals: #('Base>>#bar') asSet.
	self assert: (footprint entriesAt: 'Base>>#bar') first origin equals: #pharo.
	^ footprint entriesOfKind: #inPlaceModification
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintRemovedByGt [
	<gtExample>
	| entries |
	entries := self footprintReport footprint entriesOfKind: #removedByGt.
	self
		assert: (entries collect: [ :each | each subject -> each key ]) asSet
		equals: {#package -> #Beacon.
				#class -> #Gone.
				#method -> 'Base>>#dropped'} asSet.
	^ entries
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintReplacedPackage [
	<gtExample>
	| report |
	report := self footprintReport.
	self
		assert: (self keysOfKind: #replacedPackage in: report)
		equals: {#'Zinc-HTTP'} asSet.
	self
		assert: (report footprint entriesAt: #'Zinc-HTTP') first origin
		equals: #fork.
	^ report footprint entriesOfKind: #replacedPackage
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintReplacedPackageMethod [
	<gtExample>
	| entries |
	entries := self footprintReport footprint entriesOfKind: #replacedPackageMethod.
	self
		assert: (entries collect: [ :each | each key ]) asSet
		equals: #('Zn>>#get' 'Zn>>#put' 'Zn>>#forkOnly') asSet.
	self
		assert: ((entries select: [ :each | each isChangedFromBase ])
				collect: [ :each | each key ]) asSet
		equals: #('Zn>>#get' 'Zn>>#forkOnly') asSet.
	^ entries
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintReplacement [
	<gtExample>
	| footprint |
	footprint := self footprintReport footprint.
	self
		assert: (self keysOfKind: #replacement in: self footprintReport)
		equals: #('Base>>#foo' 'Base>>#same') asSet.
	self assert: (footprint entriesAt: 'Base>>#same') first isNoOp.
	self assert: (footprint entriesAt: 'Base>>#foo') first isNoOp not.
	self
		assert: (footprint entriesAt: 'Base>>#foo') first origin
		equals: #gtAuthored.
	^ footprint entriesOfKind: #replacement
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintReport [
	<gtExample>
	| report |
	report := self
			reportOld: [ :f | 
				f method: 'Base>>#foo' source: 'foo ^ 1'.
				f method: 'Base>>#same' source: 'same ^ 1'.
				f method: 'Base>>#bar' source: 'bar ^ 1'.
				f method: 'Base>>#dropped' source: 'dropped ^ 1'.
				f method: 'Base class>>#make' source: 'make ^ self new'.
				f method: 'TBase>>#tm' source: 'tm ^ 0'.
				f method: 'Zn>>#get' source: 'get ^ 1'.
				f
					class: #Gone
					superclass: #Object
					package: 'Kernel'.
				f
					class: #Beacon
					superclass: #Object
					package: 'Beacon' ]
			new: [ :f |  ]
			gt: [ :f | 
				f
					method: 'Base>>#foo'
					source: 'foo ^ 3'
					package: 'Gt-Core'.
				f
					method: 'Base>>#same'
					source: 'same ^ 1'
					package: 'Gt-Core'.
				f method: 'Base>>#bar' source: 'bar ^ 2'.
				f method: 'Base>>#added' source: 'added ^ 1'.
				f method: 'Zn>>#get' source: 'get ^ 2'.
				f method: 'Zn>>#forkOnly' source: 'forkOnly ^ 1'.
				f
					class: #Base
					superclass: #Object
					slots: '#a #gtSlot'
					package: 'Kernel'
					traits: '{}'.
				f remove: #Gone.
				f remove: 'Base>>#dropped'.
				f removePackage: 'Beacon'.
				f
					method: 'Sub>>#foo'
					source: 'foo ^ 4'
					package: 'Gt-Core'.
				f
					method: 'Traited>>#tm'
					source: 'tm ^ 1'
					package: 'Gt-Core'.
				f
					method: 'Sub class>>#make'
					source: 'make ^ super make'
					package: 'Gt-Core'.
				f
					method: 'Base>>#gtView'
					source: 'gtView ^ 1'
					package: 'Gt-Core'.
				f
					class: #GtThing
					superclass: #Base
					package: 'Gt-Core'.
				f method: 'GtThing>>#foo' source: 'foo ^ 5' ].
	self assert: report diff changes isEmpty.
	^ report
]

{ #category : #'examples - footprint' }
GtPharoUpgradeImpactExamples >> footprintSubclassOverride [
	<gtExample>
	| entries |
	entries := self footprintReport footprint entriesOfKind: #subclassOverride.
	self
		assert: (entries collect: [ :each | each key -> each overriddenKey ]) asSet
		equals: {'Sub>>#foo' -> 'Base>>#foo'.
				'Traited>>#tm' -> 'TBase>>#tm'.
				'Sub class>>#make' -> 'Base class>>#make'} asSet.
	^ entries
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> groupColumnsAndViewsEvaluate [
	"Item columns and groupings run only when a view is shown: on a group of each type, every column evaluates on every item and on a group node, and every view of the group builds. A work group groups its findings"

	<gtExample>
	| report workGroup groups |
	report := self allRisksReport.
	workGroup := self workGroupsOpenTheirFindings.
	groups := {report impacts.
			report candidates.
			report diff changes.
			report footprint entries.
			self patchStatuses.
			workGroup}.
	groups
		do: [ :aGroup | 
			self assert: aGroup notEmpty.
			self assertItemColumnsEvaluateOn: aGroup.
			self assertGroupViewsBuildOn: aGroup ].
	self assert: workGroup byClass first class equals: GtPharoUpgradeImpactGroup.
	^ groups
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> groupViewsLeaveOutEmptyGroups [
	"A group's own grouping views leave out empty groups; the report's footprint tree still lists every kind"

	<gtExample>
	| footprint view groupView reportTree |
	footprint := self allRisksReport footprint.
	view := GtPhlowEmptyView new.
	groupView := footprint entries gtByKindFor: view.
	reportTree := footprint gtByKindFor: view.
	self
		assert: (groupView itemsBuilder value allSatisfy: [ :each | each notEmpty ]).
	self
		assert: (reportTree itemsBuilder value anySatisfy: [ :each | each isEmpty ]).
	self
		assert: reportTree itemsBuilder value size
		equals: GtPharoUpgradeFootprintEntry kinds size.
	^ groupView itemsBuilder value
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> groupsNestByPackageAndClass [
	"A group splits by package and by class into groups of its own class, sorted by title; a package has no class, so its entry is in the class group '-'. A grouping with a single group is hidden"

	<gtExample>
	| entries byPackage zinc |
	entries := self allRisksReport footprint entries.
	byPackage := entries byPackage.
	self
		assert: (byPackage collect: [ :each | each title ]) asArray
		equals: #('Gt-Core' 'Zinc-HTTP').
	self
		assert: (byPackage
				allSatisfy: [ :aGroup | 
					aGroup class = GtPharoUpgradeFootprintGroup
						and: [ aGroup allSatisfy: [ :each | each packageName = aGroup title ] ] ]).
	zinc := byPackage last.
	self
		assert: (zinc byClass collect: [ :each | each label ]) asArray
		equals: #('- (1)' 'Zn (2)').
	self
		assert: (entries gtByPackageFor: GtPhlowEmptyView new) class
		equals: GtPhlowColumnedTreeView.
	self
		assert: (zinc gtByPackageFor: GtPhlowEmptyView new) class
		equals: GtPhlowEmptyView.
	self
		assert: (zinc gtByClassFor: GtPhlowEmptyView new) class
		equals: GtPhlowColumnedTreeView.
	^ byPackage
]

{ #category : #fixtures }
GtPharoUpgradeImpactExamples >> imageLabeled: aString with: someBlocks [
	| fixture |
	fixture := GtPharoUpgradeImageFixture labeled: aString.
	self addCoreTo: fixture.
	someBlocks do: [ :each | each value: fixture ].
	^ fixture image
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> impactsByRiskAreTitledGroups [
	"One group per risk that has impacts, in the order of the risks (broken before drift), titled by the risk and labelled with its size"

	<gtExample>
	| impacts groups |
	impacts := self allRisksReport impacts
			select: [ :each | #(#drift #broken) includes: each risk ].
	groups := impacts byRisk.
	self
		assert: (groups collect: [ :each | each label ]) asArray
		equals: #('broken (2)' 'drift (1)').
	self
		assert: (groups
				allSatisfy: [ :aGroup | aGroup allSatisfy: [ :each | each risk asString = aGroup title ] ]).
	^ groups
]

{ #category : #fixtures }
GtPharoUpgradeImpactExamples >> impactsOf: aReport [
	^ (aReport impacts collect: [ :each | each identity ]) asSet
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> indirect [
	<gtExample>
	^ self
		assertImpactsOf: self indirectBuilder build
		equal: {#(#indirect #indirect 'Base>>#caller' 'Base>>#helper')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> indirectBuilder [
	^ self
		builderOld: [ :f | 
			f method: 'Base>>#caller' source: 'caller ^ 1'.
			f method: 'Base>>#helper' source: 'helper ^ 1' ]
		new: [ :f | f method: 'Base>>#caller' source: 'caller ^ self helper' ]
		gt: [ :f | 
			f
				method: 'Base>>#helper'
				source: 'helper ^ 2'
				package: 'Gt-Core' ]
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> indirectSkipsIgnoredSelectors [
	<gtExample>
	^ self
		assertImpactsOf: (self indirectBuilder
				analyzerSetup: [ :anAnalyzer | anAnalyzer ignoredSelectors: #(#helper) ];
				build)
		equal: #()
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> indirectSkipsSelectorsWithManyImplementors [
	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self indirectBuilder
					analyzerSetup: [ :anAnalyzer | anAnalyzer maximumIndirectImplementors: 0 ];
					build)
			equal: #().
	self
		assert: (report analyzer skippedByLimit at: #maximumIndirectImplementors) asArray
		equals: #(#helper).
	^ report
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> inheritedNowByAMoveUpTheMetaclassChain [
	"Pharo moves compileQuietly from ClassDescription up to Behavior, as 800 does with compileSilently:classified:notifying:. A class-side lookup goes through Class, ClassDescription and Behavior: GT's patch and GT's class-side override now override the moved method, a real move"

	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f
							class: #Behavior
							superclass: #Object
							package: 'Kernel'.
						f
							class: #ClassDescription
							superclass: #Behavior
							package: 'Kernel'.
						f
							class: #Class
							superclass: #ClassDescription
							package: 'Kernel'.
						f method: 'ClassDescription>>#compileQuietly' source: 'compileQuietly ^ 1' ]
					new: [ :f | 
						f remove: 'ClassDescription>>#compileQuietly'.
						f method: 'Behavior>>#compileQuietly' source: 'compileQuietly ^ 2' ]
					gt: [ :f | 
						f
							method: 'ClassDescription>>#compileQuietly'
							source: 'compileQuietly ^ 3'
							package: 'Gt-Core'.
						f
							method: 'Base class>>#compileQuietly'
							source: 'compileQuietly ^ super compileQuietly'
							package: 'Gt-Core' ])
			equal: {#(#inheritedNow #patchOfMovedMethod 'ClassDescription>>#compileQuietly' nil).
					#(#inheritedNow #overrideOfMovedMethod 'ClassDescription>>#compileQuietly' 'Base class>>#compileQuietly')}.
	self
		assert: ((report table
				ancestorsOf: #Base
				isMeta: true
				after: #old) collect: [ :each | each key -> each value ]) asArray
		equals: {#Object -> true.
				#Class -> false.
				#ClassDescription -> false.
				#Behavior -> false.
				#Object -> false}.
	self
		assert: ((report table methodRowAt: 'ClassDescription>>#compileQuietly') stateAt: #new)
				inheritedFrom key
		equals: 'Behavior>>#compileQuietly'.
	^ report
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> inheritedNowOverrideNowInherits [
	"Base>>#moved was already in the old base: Pharo deleted the override in Sub, it did not move it up"

	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f method: 'Base>>#moved' source: 'moved ^ 0'.
						f method: 'Sub>>#moved' source: 'moved ^ 1' ]
					new: [ :f | f remove: 'Sub>>#moved' ]
					gt: [ :f | 
						f
							class: #GtSub
							superclass: #Sub
							package: 'Gt-Core'.
						f
							method: 'GtSub>>#moved'
							source: 'moved ^ 3'
							package: 'Gt-Core' ])
			equal: {#(#inheritedNow #overrideNowInherits 'Sub>>#moved' 'GtSub>>#moved')}.
	self
		assert: ((report table methodRowAt: 'Sub>>#moved') stateAt: #new) inheritedFrom key
		equals: 'Base>>#moved'.
	^ report
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> itemsKnowTheirClassAndPackage [
	"Items group by the class of their key, instance side, and by package; an impact takes them from the GT code at stake, else from the bases"

	<gtExample>
	| report overrider lostAddition |
	report := self allRisksReport.
	self
		assert: (GtPharoUpgradeMethodRecord classNameOfKey: 'Foo class>>#bar:')
		equals: #Foo.
	self
		assert: (GtPharoUpgradeMethodRecord classNameOfKey: 'Foo>>#bar')
		equals: #Foo.
	overrider := report impacts
			detect: [ :each | each ruleName = #overrideOfRemoved ].
	self assert: overrider key equals: 'Base>>#gone'.
	self assert: overrider gtKey equals: 'Sub>>#gone'.
	self assert: overrider keyClassName equals: #Sub.
	self assert: overrider packageName equals: #'Gt-Core'.
	lostAddition := report impacts detect: [ :each | each risk = #lostAddition ].
	self assert: lostAddition gtKey isNil.
	self assert: lostAddition keyClassName equals: #Zn.
	self assert: lostAddition packageName equals: #'Zinc-HTTP'.
	self
		assert: ((report footprint entriesOfKind: #replacedPackage)
				collect: [ :each | each keyClassName ]) asArray
		equals: #(nil).
	^ overrider
]

{ #category : #'examples - key table' }
GtPharoUpgradeImpactExamples >> keyTableRowsHoldThreeStates [
	<gtExample>
	| table |
	table := self footprintReport table.
	self assert: table roles equals: #(#old #gt #new).
	self
		assert: (#('Base>>#foo' 'Base>>#added' 'Base>>#dropped')
				collect: [ :aKey | table roles collect: [ :aRole | (table methodRowAt: aKey) isPresentIn: aRole ] ])
		equals: #(#(true true true) #(false true false) #(true false true)).
	self
		assert: (#('Zn>>#get' 'Zn>>#put' 'Zn>>#forkOnly')
				allSatisfy: [ :aKey | (table methodRowAt: aKey) notNil ]).
	self assert: ((table classRowAt: #Base) is: #gt sameAs: #old) not.
	self assert: ((table classRowAt: #Gone) isPresentIn: #gt) not.
	^ table
]

{ #category : #fixtures }
GtPharoUpgradeImpactExamples >> keysOfKind: aKind in: aReport [
	^ ((aReport footprint entriesOfKind: aKind) collect: [ :each | each key ])
		asSet
]

{ #category : #'examples - lost addition' }
GtPharoUpgradeImpactExamples >> lostAdditionByAMoveIntoAReplacedPackage [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | f method: 'Base>>#moved' source: 'moved ^ 1' ]
				new: [ :f | 
					f
						method: 'Base>>#moved'
						source: 'moved ^ 1'
						package: 'Zinc-HTTP' ]
				gt: [ :f |  ])
		equal: {#(#lostAddition #lostAddition 'Base>>#moved' nil)}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> lostAdditionOfMethodAndClass [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f |  ]
				new: [ :f | 
					f
						method: 'Zn>>#newApi'
						source: 'newApi ^ 1'
						package: 'Zinc-HTTP'.
					f
						class: #ZnNew
						superclass: #Object
						package: 'Zinc-HTTP' ]
				gt: [ :f |  ])
		equal: {#(#lostAddition #lostAddition 'Zn>>#newApi' nil).
				#(#lostAddition #lostAddition #ZnNew nil)}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> lostChangeExcludedWhenForkEqualsNewPharo [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | 
					f
						method: 'Zn>>#get'
						source: 'get ^ 1'
						package: 'Zinc-HTTP' ]
				new: [ :f | 
					f
						method: 'Zn>>#get'
						source: 'get ^ 2'
						package: 'Zinc-HTTP' ]
				gt: [ :f | 
					f
						method: 'Zn>>#get'
						source: 'get ^ 2'
						package: 'Zinc-HTTP' ])
		equal: {#(#backport #backport 'Zn>>#get' nil)}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> lostChangeForkDiverged [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | 
					f
						method: 'Zn>>#get'
						source: 'get ^ 1'
						package: 'Zinc-HTTP' ]
				new: [ :f | 
					f
						method: 'Zn>>#get'
						source: 'get ^ 2'
						package: 'Zinc-HTTP' ]
				gt: [ :f | 
					f
						method: 'Zn>>#get'
						source: 'get ^ 3'
						package: 'Zinc-HTTP' ])
		equal: {#(#lostChange #diverged 'Zn>>#get' nil)}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> lostChangeForkKeptOldPharo [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f | 
					f
						method: 'Zn>>#get'
						source: 'get ^ 1'
						package: 'Zinc-HTTP' ]
				new: [ :f | 
					f
						method: 'Zn>>#get'
						source: 'get ^ 2'
						package: 'Zinc-HTTP' ]
				gt: [ :f |  ])
		equal: {#(#lostChange #keptOld 'Zn>>#get' nil)}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> lostChangeOfAClass [
	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f |  ]
					new: [ :f | 
						f
							class: #Zn
							superclass: #Object
							slots: '#x'
							package: 'Zinc-HTTP'
							traits: '{}' ]
					gt: [ :f |  ])
			equal: {#(#lostChange #keptOld #Zn nil)}.
	self assert: report impacts first footprintKey equals: #'Zinc-HTTP'.
	^ report
]

{ #category : #'examples - candidates' }
GtPharoUpgradeImpactExamples >> markersWithoutOriginalAreSplit [
	<gtExample>
	| report |
	report := self
			reportOld: [ :f | f version: 'Pharo-13.0.0+SNAPSHOT.build.750.sha.81f614957c' ]
			new: [ :f |  ]
			gt: [ :f | 
				f
					method: 'Base>>#strict'
					source: 'strict ^ 1'
					package: 'Gt-Core'
					patch: #StrictComparison.
				f
					method: 'Base>>#oldApi'
					source: 'oldApi ^ 1'
					package: 'Kernel'
					patch: #Pharo12.
				f
					class: #GtOnly
					superclass: #Object
					package: 'Gt-Core'.
				f
					method: 'GtOnly>>#x'
					source: 'x ^ 1'
					package: 'Gt-Core'
					patch: #Pharo.
				f
					method: 'Base>>#stale'
					source: 'stale ^ 1'
					package: 'Gt-Core'
					patch: #Pharo ].
	self
		assert: (#(#nonVersionMarker #compatibility #staleMarker)
				collect: [ :aList | 
					aList
						-> ((report candidatesIn: aList) collect: [ :each | each key -> each action ])
								asArray ])
		equals: {#nonVersionMarker -> {'Base>>#strict' -> #none}.
				#compatibility
					-> {'Base>>#oldApi' -> #keep.
							'GtOnly>>#x' -> #keep}.
				#staleMarker -> {'Base>>#stale' -> #review}}.
	^ report
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> noOpPatchHasNoImpact [
	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | f method: 'Base>>#same' source: 'same ^ 1' ]
					new: [ :f |  ]
					gt: [ :f | 
						f
							method: 'Base>>#same'
							source: 'same ^ 1'
							package: 'Gt-Core' ])
			equal: #().
	self
		assert: ((report candidatesIn: #noOp) collect: [ :each | each key -> each action ])
				asArray
		equals: {'Base>>#same' -> #removeGtMethod}.
	^ report
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> onlyRealChangesRaiseRisks [
	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f method: 'Base>>#foo' source: 'foo ^ 1'.
						f method: 'Base>>#bar' source: 'bar ^ 1' ]
					new: [ :f | 
						f
							method: 'Base>>#foo'
							source: 'foo
	"only a comment"
	^ 1'.
						f
							method: 'Base>>#bar'
							source: 'bar ^ 1'
							package: 'Kernel-Moved' ]
					gt: [ :f | 
						f
							method: 'Base>>#foo'
							source: 'foo ^ 3'
							package: 'Gt-Core'.
						f
							method: 'Base>>#bar'
							source: 'bar ^ 3'
							package: 'Gt-Core' ])
			equal: #().
	self
		assert: (report diff methodChanges collect: [ :each | each key -> each grade ]) asSet
		equals: {'Base>>#foo' -> #formattingOnly.
				'Base>>#bar' -> #packageOnly} asSet.
	^ report
]

{ #category : #fixtures }
GtPharoUpgradeImpactExamples >> origin [
	^ GtPharoUpgradeOrigin
		repositoryByPackage: {'Gt-Core' -> 'feenkcom/gtoolkit-core'.
				'Gt-Tests' -> 'feenkcom/gtoolkit-core'.
				'Zinc-HTTP' -> 'feenkcom/zinc'} asDictionary
]

{ #category : #'examples - origin' }
GtPharoUpgradeImpactExamples >> originOfPackages [
	<gtExample>
	| origin |
	origin := GtPharoUpgradeOrigin
			repositoryByPackage: {'Gt-Core' -> 'feenkcom/gtoolkit-core'.
					'Stamp-Core' -> 'feenkcom/stamp'.
					'NeoJSON-Core' -> 'svenvc/NeoJSON'.
					'Zinc-HTTP' -> 'feenkcom/zinc'.
					'Beacon-Core' -> 'feenkcom/gtoolkit-beacon'} asDictionary.
	origin oldBasePackages: #(#Kernel #'Zinc-HTTP' #'Beacon-Core') asSet.
	self
		assert: (#('Gt-Core' 'Stamp-Core' 'NeoJSON-Core' 'Zinc-HTTP' 'Beacon-Core' 'BaselineOfGToolkit' 'Kernel')
				collect: [ :each | origin originOf: each ])
		equals: #(#gtAuthored #fork #fork #fork #fork #gtAuthored #pharo).
	self
		assert: (#('Gt-Core' 'Zinc-HTTP' 'Beacon-Core' 'Stamp-Core' 'Kernel')
				collect: [ :each | origin isReplacedPackage: each ])
		equals: #(false true true false false).
	^ origin
]

{ #category : #'examples - origin' }
GtPharoUpgradeImpactExamples >> originWithAnOverriddenForkList [
	<gtExample>
	| origin |
	origin := self originOfPackages.
	origin forkRepositoryNames: #('gtoolkit-core').
	self
		assert: (#('Gt-Core' 'Stamp-Core') collect: [ :each | origin originOf: each ])
		equals: #(#fork #gtAuthored).
	^ origin
]

{ #category : #'examples - sources' }
GtPharoUpgradeImpactExamples >> packageEntriesHaveNoSourceViews [
	"A package GT removes, named like one of its classes, shows no class definition as its source"

	<gtExample>
	| report entry |
	report := self footprintReport.
	entry := (report footprint entriesAt: #Beacon)
			detect: [ :each | each subject = #package ].
	self assert: entry kind equals: #removedByGt.
	self assert: (report table recordAt: #Beacon in: #old) notNil.
	self assert: (entry sourceDiffFrom: #old to: #gt) isNil.
	^ entry
]

{ #category : #'examples - sources' }
GtPharoUpgradeImpactExamples >> patchStatusAndCandidateDiffAgainstTheOriginal [
	"A gtPharoPatch: method and an unmarked override compare with the Pharo method they stand for"

	<gtExample>
	| report status candidate |
	report := self
			reportOld: [ :f | 
				f method: 'Base>>#foo' source: 'foo ^ 1'.
				f method: 'Base>>#bar' source: 'bar ^ 1' ]
			new: [ :f | f method: 'Base>>#foo' source: 'foo ^ 2' ]
			gt: [ :f | 
				f
					method: 'Sub>>#foo'
					source: 'foo <gtPharoPatch: #Pharo> ^ 3'
					package: 'Gt-Core'
					patch: #Pharo.
				f
					method: 'Sub>>#bar'
					source: 'bar ^ 3'
					package: 'Gt-Core' ].
	status := report patchStatuses detect: [ :each | each key = 'Sub>>#foo' ].
	self assert: status sourceBaseKey equals: 'Base>>#foo'.
	self assert: (status sourceDiffFrom: #old to: #new) toText equals: 'foo ^ 2'.
	self
		assert: (status sourceDiffFrom: #old to: #gt) toText
		equals: 'foo <gtPharoPatch: #Pharo> ^ 3'.
	candidate := report candidates detect: [ :each | each key = 'Sub>>#bar' ].
	self assert: candidate list equals: #subclassOverride.
	self assert: candidate sourceBaseKey equals: 'Base>>#bar'.
	self
		assert: (candidate sourceDiffFrom: #old to: #gt) fromText
		equals: 'bar ^ 1'.
	self assert: (candidate sourceDiffFrom: #old to: #new) isDifferent not.
	^ status
]

{ #category : #'examples - patch status' }
GtPharoUpgradeImpactExamples >> patchStatuses [
	<gtExample>
	| report statuses |
	report := self
			reportOld: [ :f | 
				#('p1' 'p2' 'p3' 'p4')
					do: [ :each | f method: 'Base>>#' , each source: each , ' ^ 1' ].
				f method: 'TBase>>#tm' source: 'tm ^ 0'.
				f method: 'Base class>>#make' source: 'make ^ self new' ]
			new: [ :f | 
				f method: 'Base>>#p2' source: 'p2 ^ 3'.
				f remove: 'Base>>#p3'.
				f method: 'Base>>#p4' source: 'p4 ^ 2' ]
			gt: [ :f | 
				#('p1' 'p2' 'p3' 'p4' 'p5')
					do: [ :each | 
						f
							method: 'Base>>#' , each
							source: each , ' ^ 2'
							package: 'Gt-Core'
							patch: #Pharo ].
				f
					method: 'Traited>>#tm'
					source: 'tm ^ 5'
					package: 'Gt-Core'
					patch: #Pharo.
				f
					method: 'Sub class>>#make'
					source: 'make ^ 5'
					package: 'Gt-Core'
					patch: #Pharo ].
	statuses := report patchStatuses.
	self
		assert: (statuses collect: [ :each | each key -> each status ]) asArray
		equals: {'Base>>#p2' -> #originalChanged.
				'Base>>#p3' -> #originalRemoved.
				'Base>>#p4' -> #equalToNewPharo.
				'Base>>#p1' -> #originalUnchanged.
				'Sub class>>#make' -> #originalUnchanged.
				'Traited>>#tm' -> #originalUnchanged.
				'Base>>#p5' -> #noOriginal}.
	self
		assert: ((statuses select: [ :each | each key beginsWith: 'Base>>' ])
				collect: [ :each | each originalKey ]) asArray
		equals: #('Base>>#p2' 'Base>>#p3' 'Base>>#p4' 'Base>>#p1' nil).
	self
		assert: ((statuses reject: [ :each | each key beginsWith: 'Base>>' ])
				collect: [ :each | each originalKey ]) asArray
		equals: #('Base class>>#make' 'TBase>>#tm').
	^ statuses
]

{ #category : #'examples - port workbench' }
GtPharoUpgradeImpactExamples >> portWorkbenchGroupsFindingsByRootCause [
	"The send of the removed Gone>>#helper belongs to the removal of Gone; the rename item bites first in GT code (phase 3), its test reference later (phase 4)"

	<gtExample>
	| workbench |
	workbench := self portWorkbenchReport
			portWorkbenchTrackedIn: FileSystem memory root / 'port-workbench.ston'.
	self
		assert: (workbench workItems
				collect: [ :each | 
					{each rootCause.
						each phase.
						each impacts size} ])
		equals: #(#('removal of Gone' 1 2) #('rename RBThing -> ReThing' 3 2)).
	self
		assert: (workbench phaseGroups collect: [ :each | each items size ])
		equals: #(1 0 1 0 0).
	self
		assert: (workbench ownerGroups collect: [ :each | each title ])
		equals: #('GT, repository unknown' 'feenkcom/gtoolkit-core').
	self assert: workbench renameItems size equals: 1.
	^ workbench
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> portWorkbenchKeepsOneGtMethodInOneItem [
	"GT's Base>>#foo has a Conflict, a compile problem and a send of the removed helper2: one work item, the one of the GT method"

	<gtExample>
	| report workbench |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f method: 'Base>>#foo' source: 'foo ^ 1'.
						f method: 'Base>>#helper2' source: 'helper2 ^ 1' ]
					new: [ :f | 
						f method: 'Base>>#foo' source: 'foo ^ 2'.
						f remove: 'Base>>#helper2'.
						f
							compileResults: {{'Base'.
										'0'.
										'foo'.
										'ok'.
										#().
										#().
										#('helper2').
										#()}} ]
					gt: [ :f | 
						f
							method: 'Base>>#foo'
							source: 'foo ^ self helper2'
							package: 'Gt-Core' ])
			equal: {#(#conflict #replacement 'Base>>#foo' nil).
					#(#broken #selfSendNotUnderstood 'Base>>#foo' nil 'helper2').
					#(#broken #senderOfRemoved 'Base>>#helper2' 'Base>>#foo')}.
	self
		assert: (report impacts collect: [ :each | each rootCause ]) asSet
		equals: #('Base>>#foo' 'missing selector helper2') asSet.
	workbench := report
			portWorkbenchTrackedIn: FileSystem memory root / 'port-workbench.ston'.
	self
		assert: (workbench workItems
				collect: [ :each | 
					{each rootCause.
						each impacts size} ])
		equals: #(#('Base>>#foo' 3)).
	^ workbench
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> portWorkbenchPhasesAndIndirectGrouping [
	"A reference through an alias does not stop the load, even from a baseline; a redefined class whose slots Pharo removes does. Test code is found by Pharo's test-package rule or the class (*Examples), so the examples engine package is GT code. Indirect findings group by the GT patch"

	<gtExample>
	| workbench phaseOfRelated |
	workbench := (self
			reportOld: [ :f | 
				f
					class: #RBThing
					superclass: #Object
					package: 'Kernel'.
				f
					class: #Session
					superclass: #Object
					slots: '#manager #properties'
					package: 'Kernel'
					traits: '{}'.
				#('helper' 'callerA' 'callerB')
					do: [ :each | f method: 'Base>>#' , each source: each , ' ^ 1' ] ]
			new: [ :f | 
				f remove: #RBThing.
				f
					class: #ReThing
					superclass: #Object
					package: 'Kernel'.
				f alias: #RBThing to: #ReThing.
				f
					class: #Session
					superclass: #Object
					slots: '#manager'
					package: 'Kernel'
					traits: '{}'.
				#('callerA' 'callerB')
					do: [ :each | f method: 'Base>>#' , each source: each , ' ^ self helper' ] ]
			gt: [ :f | 
				f
					method: 'Base>>#helper'
					source: 'helper ^ 3'
					package: 'Gt-Core'.
				f
					class: #Session
					superclass: #Object
					slots: '#manager #properties #id'
					package: 'Kernel'
					traits: '{}'.
				f
					class: #BaselineOfGt
					superclass: #Object
					package: 'BaselineOfGt'.
				f
					method: 'BaselineOfGt>>#useParser'
					source: 'useParser ^ RBThing new'
					package: 'BaselineOfGt'.
				f
					class: #GtThingExamples
					superclass: #Object
					package: 'Gt-Core'.
				f
					method: 'GtThingExamples>>#thing'
					source: 'thing ^ RBThing new'
					package: 'Gt-Core'.
				f
					method: 'Base>>#engine'
					source: 'engine ^ RBThing new'
					package: 'GToolkit-Examples' ])
			portWorkbenchTrackedIn: FileSystem memory root / 'port-workbench.ston'.
	self
		assert: (workbench workItems
				collect: [ :each | 
					{each rootCause.
						each phase.
						each impacts size} ])
		equals: #(#(#Session 1 1) #('rename RBThing -> ReThing' 3 3) #('changed callers of the GT patch Base>>#helper' 5 2)).
	phaseOfRelated := [ :aKey | 
		workbench
			phaseOf: (workbench impacts detect: [ :each | each relatedKey = aKey ]) ].
	self assert: (phaseOfRelated value: 'BaselineOfGt>>#useParser') equals: 3.
	self assert: (phaseOfRelated value: 'Base>>#engine') equals: 3.
	self assert: (phaseOfRelated value: 'GtThingExamples>>#thing') equals: 4.
	^ workbench
]

{ #category : #'examples - port workbench' }
GtPharoUpgradeImpactExamples >> portWorkbenchReport [
	<gtExample>
	^ self
		reportOld: [ :f | 
			f
				class: #Gone
				superclass: #Object
				package: 'Kernel'.
			f method: 'Gone>>#helper' source: 'helper ^ 1'.
			f
				class: #RBThing
				superclass: #Object
				package: 'Kernel' ]
		new: [ :f | 
			f remove: 'Gone>>#helper'.
			f remove: #Gone.
			f remove: #RBThing.
			f
				class: #ReThing
				superclass: #Object
				package: 'Kernel'.
			f alias: #RBThing to: #ReThing ]
		gt: [ :f | 
			f
				method: 'Gone>>#gtExt'
				source: 'gtExt ^ self helper'
				package: 'Gt-Core'.
			f
				class: #GtThingSub
				superclass: #RBThing
				package: 'Gt-Core'.
			f
				method: 'Base>>#useIt'
				source: 'useIt ^ RBThing new'
				package: 'Gt-Core-Tests' ]
]

{ #category : #'examples - port workbench' }
GtPharoUpgradeImpactExamples >> portWorkbenchTracksDeltaAndAcceptedFindings [
	"One STON file keeps the finding ids of the recorded run and the accepted findings"

	<gtExample>
	| file first again other backport |
	file := FileSystem memory root / 'port-workbench.ston'.
	first := self allRisksReport portWorkbenchTrackedIn: file.
	self assert: first newImpacts isEmpty.
	first recordRun.
	backport := first impacts detect: [ :each | each risk = #backport ].
	self assert: backport findingId equals: 'backport/backport/Base>>#back/-/-'.
	first accept: backport because: 'GT keeps its backport'.
	self assert: (file contents includesSubstring: 'GT keeps its backport').
	again := self allRisksReport portWorkbenchTrackedIn: file.
	self assert: again newImpacts isEmpty.
	self assert: again resolvedFindingIds isEmpty.
	self
		assert: (again accepted at: backport findingId)
		equals: 'GT keeps its backport'.
	self assert: again openImpacts size equals: again impacts size - 1.
	other := self portWorkbenchReport portWorkbenchTrackedIn: file.
	self assert: other newImpacts size equals: other impacts size.
	self assert: other resolvedFindingIds size equals: first impacts size.
	^ other
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> portWorkbenchWarnsAboutAnotherBasePairAndAcceptsIds [
	"A tracking file of another base pair gives a warning until this run is recorded; a finding can be accepted by its id"

	<gtExample>
	| file workbench id |
	file := FileSystem memory root / 'port-workbench.ston'.
	file
		writeStreamDo: [ :aStream | 
			STON
				put: (Dictionary new
						at: 'oldBase' put: 'Pharo 13 build 750';
						at: 'newBase' put: 'Pharo 14 build 800';
						at: 'findings' put: #();
						at: 'accepted' put: Dictionary new;
						yourself)
				onStream: aStream ].
	workbench := self allRisksReport portWorkbenchTrackedIn: file.
	self
		assert: workbench trackingWarning
		equals: 'the tracking file holds a run of Pharo 13 build 750 -> Pharo 14 build 800, this run is old base -> new base'.
	self assert: workbench summaryItems first key equals: 'Warning'.
	id := 'backport/backport/Base>>#back/-/-'.
	workbench accept: id because: 'accepted by id'.
	self
		assert: (workbench
				isAccepted: (workbench impacts detect: [ :each | each findingId = id ])).
	self assert: workbench openImpacts size equals: workbench impacts size - 1.
	self assert: workbench trackingWarning notNil.
	workbench recordRun.
	self assert: workbench trackingWarning isNil.
	self
		assert: (self allRisksReport portWorkbenchTrackedIn: file) trackingWarning isNil.
	^ workbench
]

{ #category : #'examples - candidates' }
GtPharoUpgradeImpactExamples >> pragmaOnlyPatchIsRemovable [
	"A GT method that is the old base method plus the gtPharoPatch: pragma patches nothing; a patch that also changes the code stays"

	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f method: 'Base>>#same' source: 'same ^ 1 + 2'.
						f method: 'Base>>#fixed' source: 'fixed ^ 1' ]
					new: [ :f |  ]
					gt: [ :f | 
						f
							method: 'Base>>#same'
							source: 'same
	"Pharo has the fix"
	<gtPharoPatch: #Pharo12>
	^ 1+2'
							package: 'Gt-Core'
							patch: #Pharo12.
						f
							method: 'Base>>#fixed'
							source: 'fixed <gtPharoPatch: #Pharo> ^ 2'
							package: 'Gt-Core'
							patch: #Pharo ])
			equal: #().
	self
		assert: ((report candidatesIn: #pragmaOnly) collect: [ :each | each key -> each action ])
				asArray
		equals: {'Base>>#same' -> #removeGtMethod}.
	self
		assert: (report footprint entriesAt: 'Base>>#fixed') first isPragmaOnly not.
	self
		assert: (report removablePatches collect: [ :each | each key ]) asArray
		equals: #('Base>>#same').
	^ report
]

{ #category : #'examples - port workbench' }
GtPharoUpgradeImpactExamples >> renameCandidatesForARemovedClassWithoutAlias [
	"Gone has no alias: it stays a removal (Broken), and the workbench shows GoneV2 as a candidate (2 of 4 selectors shared); Other shares 1 of 3, below the minimum score"

	<gtExample>
	| report workbench candidates |
	report := self
			reportOld: [ :f | 
				f
					class: #Gone
					superclass: #Object
					package: 'Kernel'.
				#('a' 'b' 'c')
					do: [ :each | f method: 'Gone>>#' , each source: each , ' ^ 1' ] ]
			new: [ :f | 
				#('a' 'b' 'c') do: [ :each | f remove: 'Gone>>#' , each ].
				f remove: #Gone.
				#(#GoneV2 #Other)
					do: [ :each | 
						f
							class: each
							superclass: #Object
							package: 'Kernel' ].
				#('a' 'b' 'd')
					do: [ :each | f method: 'GoneV2>>#' , each source: each , ' ^ 2' ].
				f method: 'Other>>#a' source: 'a ^ 3' ]
			gt: [ :f | 
				f
					method: 'Gone>>#gtExt'
					source: 'gtExt ^ 1'
					package: 'Gt-Core' ].
	self assert: (report impactsOfRisk: #renamed) isEmpty.
	workbench := report
			portWorkbenchTrackedIn: FileSystem memory root / 'port-workbench.ston'.
	candidates := workbench renameCandidates.
	self
		assert: (candidates collect: [ :each | each key ]) asArray
		equals: #(#Gone).
	self
		assert: (candidates first value collect: [ :each | each candidateName -> each score ])
				asArray
		equals: {#GoneV2 -> (1 / 2)}.
	^ workbench
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> renameFailsOnlyWhereGtOverwritesPharo [
	"An overwrite of a Pharo method through a rename fails the check and shows the overwritten method; a merge does not fail"

	<gtExample>
	| report overwrite merge |
	report := self renamedClassMethodsAreRenamedNotBroken.
	overwrite := report impacts
			detect: [ :each | each ruleName = #overwritesTargetMethod ].
	merge := report impacts detect: [ :each | each ruleName = #mergesIntoTarget ].
	self assert: overwrite isFailing.
	self assert: merge isFailing not.
	self
		assert: ((report impacts reject: [ :each | each isFailing ])
				collect: [ :each | each ruleName ]) asSet
		equals: #(#mergesIntoTarget #subclassOfRenamedClass) asSet.
	self assert: overwrite overwrittenKey equals: 'ReThing>>#changeString'.
	self
		assert: overwrite sourceKeys asArray
		equals: #(#RBThing 'RBThing>>#changeString' 'ReThing>>#changeString').
	self
		assert: ((overwrite labelledTexts collect: [ :each | each key ])
				includes: 'New Pharo: ReThing>>#changeString').
	self assert: report verdict equals: 'FAIL: renamed 1'.
	^ overwrite
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> renamedClassMethodsAreRenamedNotBroken [
	"GT code that overrides, self-sends and super-sends a method of a renamed class finds it on the alias target after the upgrade: no Broken and no Conflict, only Renamed"

	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f
							class: #RBThing
							superclass: #Object
							package: 'Kernel'.
						f method: 'RBThing>>#foo' source: 'foo ^ 1'.
						f method: 'RBThing>>#changeString' source: 'changeString ^ 1' ]
					new: [ :f | 
						f remove: 'RBThing>>#foo'.
						f remove: 'RBThing>>#changeString'.
						f remove: #RBThing.
						f
							class: #ReThing
							superclass: #Object
							package: 'Kernel'.
						f method: 'ReThing>>#foo' source: 'foo ^ 1'.
						f method: 'ReThing>>#changeString' source: 'changeString ^ 2'.
						f alias: #RBThing to: #ReThing ]
					gt: [ :f | 
						f
							method: 'RBThing>>#changeString'
							source: 'changeString ^ 3'
							package: 'Gt-Core'.
						f
							method: 'RBThing>>#gtFoo'
							source: 'gtFoo ^ self foo'
							package: 'Gt-Core'.
						f
							class: #GtThingSub
							superclass: #RBThing
							package: 'Gt-Core'.
						f
							method: 'GtThingSub>>#bar'
							source: 'bar ^ self foo'
							package: 'Gt-Core'.
						f
							class: #GtOtherSub
							superclass: #RBThing
							package: 'Gt-Core'.
						f
							method: 'GtOtherSub>>#foo'
							source: 'foo ^ super foo'
							package: 'Gt-Core' ])
			equal: {#(#renamed #overwritesTargetMethod #RBThing 'RBThing>>#changeString').
					#(#renamed #mergesIntoTarget #RBThing 'RBThing>>#gtFoo').
					#(#renamed #subclassOfRenamedClass #RBThing #GtThingSub).
					#(#renamed #subclassOfRenamedClass #RBThing #GtOtherSub)}.
	self
		assert: ((report table methodRowAt: 'RBThing>>#foo') stateAt: #new) aliasTarget
		equals: #ReThing.
	self
		assert: (report table
				definerOf: #foo
				from: #GtThingSub
				isMeta: false
				after: #new) key
		equals: 'ReThing>>#foo'.
	^ report
]

{ #category : #'examples - renamed' }
GtPharoUpgradeImpactExamples >> renamedClassTakesGtCodeToItsTarget [
	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f
							class: #RBThing
							superclass: #Object
							package: 'Kernel' ]
					new: [ :f | 
						f remove: #RBThing.
						f
							class: #ReThing
							superclass: #Object
							package: 'Kernel'.
						f method: 'ReThing>>#changeString' source: 'changeString ^ 2'.
						f alias: #RBThing to: #ReThing ]
					gt: [ :f | 
						f
							method: 'RBThing>>#changeString'
							source: 'changeString ^ 3'
							package: 'Gt-Core'.
						f
							method: 'RBThing>>#gtNew'
							source: 'gtNew ^ 1'
							package: 'Gt-Core'.
						f
							class: #GtThingSub
							superclass: #RBThing
							package: 'Gt-Core'.
						f
							class: #GtThingSubSub
							superclass: #GtThingSub
							package: 'Gt-Core'.
						f
							method: 'Base>>#useIt'
							source: 'useIt ^ RBThing new'
							package: 'Gt-Core' ])
			equal: {#(#renamed #overwritesTargetMethod #RBThing 'RBThing>>#changeString').
					#(#renamed #mergesIntoTarget #RBThing 'RBThing>>#gtNew').
					#(#renamed #subclassOfRenamedClass #RBThing #GtThingSub).
					#(#renamed #subclassOfRenamedClass #RBThing #GtThingSubSub).
					#(#renamed #referenceToRenamedClass #RBThing 'Base>>#useIt')}.
	self
		assert: (report impacts collect: [ :each | each rootCause ]) asSet asArray
		equals: #('rename RBThing -> ReThing').
	self
		assert: ((report table classRowAt: #RBThing) stateAt: #new) aliasTarget
		equals: #ReThing.
	^ report
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> renamedHierarchyFindsGtCodeOnOldNames [
	"Both classes are renamed. GT's super send from RBSubThing reaches GT's extension on RBThing, which lands on ReThing: the compile check of the plain new base reports it, the lookup with GT's code finds it. ReSubThing>>#copyState is the renamed RBSubThing>>#copyState: it hid GT's RBThing>>#copyState before, so it is no Shadowing"

	<gtExample>
	| report |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f
							class: #RBThing
							superclass: #Object
							package: 'Kernel'.
						f
							class: #RBSubThing
							superclass: #RBThing
							package: 'Kernel'.
						f method: 'RBSubThing>>#copyState' source: 'copyState ^ 2' ]
					new: [ :f | 
						f remove: #RBSubThing.
						f remove: #RBThing.
						f
							class: #ReThing
							superclass: #Object
							package: 'Kernel'.
						f
							class: #ReSubThing
							superclass: #ReThing
							package: 'Kernel'.
						f method: 'ReSubThing>>#copyState' source: 'copyState ^ 2'.
						f alias: #RBThing to: #ReThing.
						f alias: #RBSubThing to: #ReSubThing.
						f
							compileResults: {{'ReSubThing'.
										'0'.
										'gtHelper'.
										'ok'.
										#().
										#().
										#().
										#('gtHelper')}} ]
					gt: [ :f | 
						f
							method: 'RBThing>>#gtHelper'
							source: 'gtHelper ^ 1'
							package: 'Gt-Core'.
						f
							method: 'RBThing>>#copyState'
							source: 'copyState ^ 1'
							package: 'Gt-Core'.
						f
							method: 'RBSubThing>>#gtHelper'
							source: 'gtHelper ^ super gtHelper'
							package: 'Gt-Core' ])
			equal: {#(#renamed #mergesIntoTarget #RBThing 'RBThing>>#gtHelper').
					#(#renamed #mergesIntoTarget #RBThing 'RBThing>>#copyState').
					#(#renamed #mergesIntoTarget #RBSubThing 'RBSubThing>>#gtHelper')}.
	self
		assert: (report table
				firstDefinerOf: #gtHelper
				above: #RBSubThing
				isMeta: false
				after: #new) key
		equals: 'RBThing>>#gtHelper'.
	self
		assert: (report table
				firstDefinerOf: #copyState
				above: #ReSubThing
				isMeta: false
				after: #new) key
		equals: 'RBThing>>#copyState'.
	self assert: report table compileCheck newProblems isEmpty.
	^ report
]

{ #category : #fixtures }
GtPharoUpgradeImpactExamples >> reportOld: anOldBlock new: aNewBlock gt: aGtBlock [
	^ (self
		builderOld: anOldBlock
		new: aNewBlock
		gt: aGtBlock) build
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> reportTreesOpenGroups [
	"The group nodes of every grouping tree of the report, its Pharo diff and its footprint are groups of the item type, so a node opens on the group's views; an item node has no children"

	<gtExample>
	| report view |
	report := self allRisksReport.
	view := GtPhlowEmptyView new.
	self
		assertTree: (report gtImpactsFor: view)
		hasGroupNodesOf: GtPharoUpgradeImpactGroup.
	self
		assertTree: (report gtImpactsByGtElementFor: view)
		hasGroupNodesOf: GtPharoUpgradeImpactGroup.
	self
		assertTree: (report gtPatchStatusFor: view)
		hasGroupNodesOf: GtPharoUpgradePatchStatusGroup.
	self
		assertTree: (report gtUnmarkedPatchesFor: view)
		hasGroupNodesOf: GtPharoUpgradeCandidateGroup.
	self
		assertTree: (report gtAllUnmarkedPatchesFor: view)
		hasGroupNodesOf: GtPharoUpgradeCandidateGroup.
	self
		assertTree: (report gtUpgradeIndependentFor: view)
		hasGroupNodesOf: GtPharoUpgradeCandidateGroup.
	self
		assertTree: (report diff gtChangesByPackageFor: view)
		hasGroupNodesOf: GtPharoUpgradeChangeGroup.
	self
		assertTree: (report footprint gtByKindFor: view)
		hasGroupNodesOf: GtPharoUpgradeFootprintGroup.
	^ report
]

{ #category : #'examples - differential' }
GtPharoUpgradeImpactExamples >> rowsFromGtSideMissOnlyImpactsThatStartFromTheNewBase [
	"The differential example: the rules on the rows reached from the footprint and the dependence surface, against the rules on every changed row"

	<gtExample>
	| report fromGtSide fromDiff |
	report := self allRisksReport.
	fromGtSide := (report analyzer impactsOnRows: report table surfaceRows)
			collect: [ :each | each identity ].
	fromDiff := (report analyzer impactsOnRows: report table rowsToTest)
			collect: [ :each | each identity ].
	self assert: (fromGtSide allSatisfy: [ :each | fromDiff includes: each ]).
	self
		assert: ((fromDiff reject: [ :each | fromGtSide includes: each ])
				collect: [ :each | each second ]) asSet
		equals: #(#lostAddition #newOverride #shadowedExtension #indirect) asSet.
	^ {fromGtSide.
		fromDiff}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> shadowedExtension [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f |  ]
				new: [ :f | f method: 'Sub>>#ext' source: 'ext ^ 1' ]
				gt: [ :f | 
					f
						method: 'Base>>#ext'
						source: 'ext ^ 2'
						package: 'Gt-Core' ])
		equal: {#(#shadowing #shadowedExtension 'Sub>>#ext' 'Base>>#ext')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> shadowingNewOverrideByExtensionOnPharoSubclass [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f |  ]
				new: [ :f | f method: 'Base>>#hook' source: 'hook ^ 1' ]
				gt: [ :f | 
					f
						method: 'Sub>>#hook'
						source: 'hook ^ 2'
						package: 'Gt-Core' ])
		equal: {#(#shadowing #newOverride 'Base>>#hook' 'Sub>>#hook')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> shadowingNewOverrideByGtClass [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f |  ]
				new: [ :f | f method: 'Base>>#hook' source: 'hook ^ 1' ]
				gt: [ :f | 
					f
						class: #GtThing
						superclass: #Base
						package: 'Gt-Core'.
					f
						method: 'GtThing>>#hook'
						source: 'hook ^ 2'
						package: 'Gt-Core' ])
		equal: {#(#shadowing #newOverride 'Base>>#hook' 'GtThing>>#hook')}
]

{ #category : #'examples - rules' }
GtPharoUpgradeImpactExamples >> shadowingReplacedAddition [
	<gtExample>
	^ self
		assertImpactsOf: (self
				reportOld: [ :f |  ]
				new: [ :f | 
					f method: 'Base>>#x' source: 'x ^ 1'.
					f method: 'Base>>#y' source: 'y ^ 1' ]
				gt: [ :f | 
					f
						method: 'Base>>#x'
						source: 'x ^ 2'
						package: 'Gt-Core'.
					f
						method: 'Base>>#y'
						source: 'y ^ 2'
						package: 'Kernel'
						patch: #Pharo ])
		equal: {#(#shadowing #replacedAddition 'Base>>#x' nil).
				#(#shadowing #replacedAddition 'Base>>#y' nil)}
]

{ #category : #'examples - sources' }
GtPharoUpgradeImpactExamples >> sourceDiffsFollowTheKeyAcrossTheImages [
	"A Pharo change diffs old and new Pharo; an override diffs the method it overrides with GT's; equal sides hide the diff, an absent side shows as empty"

	<gtExample>
	| report change override row added |
	report := self
			reportOld: [ :f | f method: 'Base>>#foo' source: 'foo ^ 1' ]
			new: [ :f | f method: 'Base>>#foo' source: 'foo ^ 2' ]
			gt: [ :f | 
				f
					method: 'Sub>>#foo'
					source: 'foo ^ 3'
					package: 'Gt-Core' ].
	change := report diff changes detect: [ :each | each key = 'Base>>#foo' ].
	self assert: (change sourceDiffFrom: #old to: #new) isDifferent.
	self assert: (change sourceDiffFrom: #old to: #new) fromText equals: 'foo ^ 1'.
	self assert: (change sourceDiffFrom: #old to: #new) toText equals: 'foo ^ 2'.
	override := (report footprint entriesAt: 'Sub>>#foo') first.
	self assert: override sourceBaseKey equals: 'Base>>#foo'.
	self
		assert: (override sourceDiffFrom: #old to: #gt) printString
		equals: 'Old Pharo: Base>>#foo -> GT: Sub>>#foo'.
	self assert: (override sourceDiffFrom: #new to: #gt) fromText equals: 'foo ^ 2'.
	self assert: override compiledMethodInGt isNil.
	row := report table methodRowAt: 'Base>>#foo'.
	self assert: (row sourceDiffFrom: #old to: #gt) isDifferent not.
	self
		assert: ((row gtOldPharoVersusGtFor: GtPhlowEmptyView new) isKindOf: GtPhlowEmptyView).
	added := report table methodRowAt: 'Sub>>#foo'.
	self assert: (added sourceDiffFrom: #old to: #gt) isDifferent.
	self assert: (added sourceDiffFrom: #old to: #gt) fromText isNil.
	self
		assert: (added sourceDiffFrom: #old to: #gt) printString
		equals: 'Old Pharo: Sub>>#foo (absent) -> GT: Sub>>#foo'.
	self assert: (added sourceDiffFrom: #old to: #new) isDifferent not.
	^ override
]

{ #category : #'examples - reports' }
GtPharoUpgradeImpactExamples >> summaryNamesWhatToDo [
	"The summary is short: the verdict, the bases, and what there is to do, each opening its objects"

	<gtExample>
	| report items |
	report := self allRisksReport.
	items := report summaryItems.
	self
		assert: (items collect: [ :each | each first ]) asArray
		equals: #('Verdict' 'Bases' 'Impacts' 'Pharo changes' 'Unmarked patches' 'Removable patches').
	self assert: items first second equals: report verdict.
	self assert: items first third asArray equals: report failingImpacts asArray.
	self assert: (items at: 2) second equals: 'old base -> new base'.
	self assert: (items at: 3) third asArray equals: report impacts asArray.
	self assert: (items at: 3) third class equals: GtPharoUpgradeImpactGroup.
	^ items
]

{ #category : #'examples - candidates' }
GtPharoUpgradeImpactExamples >> testsAndObjectOverridesAreFlaggedAndHidden [
	<gtExample>
	| report |
	report := self candidatesReport.
	self
		assert: ((report candidatesIn: #gtAuthored)
				collect: [ :each | 
					each key
						-> {each isInTestPackage.
								each isObjectOverride} ]) asArray
		equals: {'Base>>#=' -> #(false true).
				'Base>>#foo' -> #(false false).
				'Base>>#testIt' -> #(true false).
				'Object>>#=' -> #(false false)}.
	self
		assert: ((report shownCandidatesIn: #gtAuthored) collect: [ :each | each key ]) asArray
		equals: #('Base>>#foo' 'Object>>#=').
	^ report candidatesIn: #gtAuthored
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeImpactExamples >> threeWayShowsGtSuperclassTraitsAndPlace [
	"GT's own superclass and trait changes are in the 3-way text, and a move names package and tag"

	<gtExample>
	| report merge |
	report := self
			assertImpactsOf: (self
					reportOld: [ :f | 
						f
							class: #Session
							superclass: #Object
							slots: '#manager'
							package: 'Kernel'
							traits: '{}' ]
					new: [ :f | 
						f
							class: #Session
							superclass: #Object
							slots: '#manager #state'
							package: 'Kernel-Sessions'
							traits: '{}' ]
					gt: [ :f | 
						f
							class: #Session
							superclass: #Base
							slots: '#manager #id'
							package: 'Kernel'
							traits: 'TBase' ])
			equal: {#(#conflict #classRedefinition #Session nil)}.
	merge := GtPharoUpgradeClassMerge row: (report table classRowAt: #Session).
	self
		assert: merge superclassChange
		equals: 'GT changes the superclass from Object to Base'.
	self assert: (merge traitChange beginsWith: 'GT changes the traits from {}').
	self
		assert: merge placeChange
		equals: 'Pharo moves it from package Kernel tag Kernel to package Kernel-Sessions tag Kernel-Sessions'.
	self
		assert: (merge description includesSubstring: 'Pharo adds slot state; GT adds slot id').
	self assert: merge hasSlotConflict.
	^ merge
]

{ #category : #'examples - candidates' }
GtPharoUpgradeImpactExamples >> unmarkedPatchesInThreeLists [
	<gtExample>
	| report |
	report := self candidatesReport.
	self
		assert: (#(#gtAuthored #fork #subclassOverride)
				collect: [ :aList | aList -> ((report candidatesIn: aList) collect: [ :each | each key ]) asArray ])
		equals: {#gtAuthored
					-> #('Base>>#=' 'Base>>#foo' 'Base>>#testIt' 'Object>>#=').
				#fork -> #('Zn>>#put').
				#subclassOverride -> #('Sub>>#foo')}.
	self
		assert: (report candidatesIn: #subclassOverride) first baseKey
		equals: 'Base>>#foo'.
	self
		assert: (report candidates collect: [ :each | each action -> each suggestedArgument ])
				asSet
		equals: {#addPragma -> #Pharo} asSet.
	^ report candidates
]

{ #category : #'examples - upgrade check' }
GtPharoUpgradeImpactExamples >> upgradeCheckFailsOnALostChange [
	<gtExample>
	| report |
	report := self lostChangeForkKeptOldPharo.
	self assert: report isPassed not.
	self assert: report verdict equals: 'FAIL: lostChange 1'.
	^ report
]

{ #category : #'examples - upgrade check' }
GtPharoUpgradeImpactExamples >> upgradeCheckFailsOnEachFailingRisk [
	<gtExample>
	| report |
	report := self allRisksReport.
	self
		assert: (report failingImpacts collect: [ :each | each risk ]) asSet
		equals: GtPharoUpgradeImpact failingRisks asSet.
	self
		assert: report verdict
		equals: 'FAIL: conflict 1, lostChange 1, lostAddition 1, broken 2, renamed 1, inheritedNow 1'.
	^ report
]

{ #category : #'examples - upgrade check' }
GtPharoUpgradeImpactExamples >> upgradeCheckPassesWithoutFailingRisks [
	<gtExample>
	| report |
	report := self driftOverride.
	self assert: report isPassed.
	self assert: report verdict equals: 'PASS'.
	^ report
]

{ #category : #'examples - port workbench' }
GtPharoUpgradeImpactExamples >> versionSpecificCodeIsLinkedToMethods [
	<gtExample>
	| report versionCode |
	report := self
			reportOld: [ :f | 
				f
					class: #BaselineOfGt
					superclass: #Object
					package: 'BaselineOfGt' ]
			new: [ :f | f method: 'Base>>#foo' source: 'foo ^ 2' ]
			gt: [ :f | 
				f
					method: 'Base>>#foo'
					source: 'foo ^ 3'
					package: 'Gt-Core'
					patch: 'Pharo14'.
				f
					method: 'Base>>#stub'
					source: 'stub ^ 1'
					package: 'GToolkit-Pharo12Stubs'.
				f
					method: 'BaselineOfGt>>#applyPatchForPharo12StubsInPharo14'
					source: 'applyPatchForPharo12StubsInPharo14 ^ 1'
					package: 'BaselineOfGt'.
				f
					method: 'Base>>#valueForPharo14:forPharo13:'
					source: 'valueForPharo14: a forPharo13: b ^ a'
					package: 'Gt-Core'.
				f
					method: 'Base>>#useIt'
					source: 'useIt ^ self valueForPharo14: 1 forPharo13: 2'
					package: 'Gt-Core' ].
	versionCode := GtPharoUpgradeVersionCode table: report table.
	self
		assert: (versionCode items
				collect: [ :each | 
					{each kind.
						each subject.
						each versions.
						each linkedKeys asSortedCollection asArray} ]) asArray
		equals: {{#patchPragma.
					'Base>>#foo'.
					'Pharo14'.
					#('Base>>#foo')}.
				{#versionPackage.
					'GToolkit-Pharo12Stubs'.
					'Pharo12'.
					#('Base>>#stub')}.
				{#baselinePatch.
					'BaselineOfGt>>#applyPatchForPharo12StubsInPharo14'.
					'Pharo12 Pharo14'.
					#('Base>>#stub' 'BaselineOfGt>>#applyPatchForPharo12StubsInPharo14')}.
				{#versionBranch.
					'Base>>#valueForPharo14:forPharo13:'.
					'Pharo14 Pharo13'.
					#('Base>>#useIt' 'Base>>#valueForPharo14:forPharo13:')}}.
	self
		assert: ((versionCode itemsLinkedTo: 'Base>>#stub') collect: [ :each | each kind ])
				asArray
		equals: #(#versionPackage #baselinePatch).
	^ versionCode
]

{ #category : #groups }
GtPharoUpgradeImpactExamples >> workGroupsOpenTheirFindings [
	"A load phase or owner of the Port workbench is a group of work items; its findings are a group of impacts, with their groupings. Without a previous run there are no new findings, also as a group"

	<gtExample>
	| workbench group |
	workbench := self portWorkbenchReport
			portWorkbenchTrackedIn: FileSystem memory root / 'port-workbench.ston'.
	group := workbench phaseGroups detect: [ :each | each notEmpty ].
	self assert: group class equals: GtPharoUpgradeWorkGroup.
	self assert: group impacts class equals: GtPharoUpgradeImpactGroup.
	self assert: group impacts notEmpty.
	self assert: group items first impacts class equals: GtPharoUpgradeImpactGroup.
	self assert: workbench newImpacts class equals: GtPharoUpgradeImpactGroup.
	self assert: workbench newImpacts isEmpty.
	^ group
]
