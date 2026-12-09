"
The real runs on the base images on disk (no download): old base 750 -> new base 754 (the minor upgrade, FAIL: lostChange 3) and 750 -> 800 (the major upgrade, with the Port workbench). Slower (about 30 to 70 s each): run them one at a time in a forked process. The first run computes and caches the snapshots.
"
Class {
	#name : #GtPharoUpgradeRealRunExamples,
	#superclass : #Object,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-Examples'
}

{ #category : #asserting }
GtPharoUpgradeRealRunExamples >> assertNoCompileProblemFromGtSlotsIn: aReport [
	"The classes that hold the slots and class variables GT adds, exploration.md's false positives: each is declared in the new base, has GT methods compiled there, and no new problem on the instance or the class side"

	| check methods declarations |
	check := aReport table compileCheck.
	methods := check methodsToCompile.
	declarations := Dictionary new.
	(check declarationsFor: methods in: #new)
		do: [ :each | 
			declarations
				at: each first
				put: (each allButFirst flatCollect: [ :someNames | someNames ]) ].
	{'MemoryLogger' -> #('recordings' 'interestingAnnouncements').
		'CircularMemoryLogger' -> #('entryCount' 'index').
		'Beacon' -> #('instance').
		'FinalizationProcess'
			-> #('MournLoopProcess' 'StopRequested' 'StoppedSemaphore').
		'ProcessMonitorTestService' -> #('mutex').
		'IceRepository' -> #('RepositoryClass')}
		do: [ :each | 
			self assert: ((declarations at: each key) includesAll: each value).
			self
				assert: (methods anySatisfy: [ :aMethod | aMethod className asString = each key ]).
			self
				assert: (check newProblems
						noneSatisfy: [ :aProblem | 
							(aProblem key asString beginsWith: each key , '>>')
								or: [ aProblem key asString beginsWith: each key , ' class>>' ] ]) ].
	self
		assert: (methods
				anySatisfy: [ :aMethod | aMethod className asString = 'FinalizationProcess' and: [ aMethod isMeta ] ])
]

{ #category : #asserting }
GtPharoUpgradeRealRunExamples >> assertNoFalseFindingOnAliasedClassesIn: aReport [
	"GT code on a renamed class finds its methods on the alias target. No Conflict on a method of an aliased class. A send or override finding on such a method stays only when the lookup from the GT method's class, resolved through the alias, finds nothing in the new base: MetacelloVersion>>#= sends versionNumber, which MetacelloVersionSpec lacks in 800. ConfigurationOf class>>#project, which BaselineOf class implements in 800, is no finding"

	| table new gt onAliases |
	table := aReport table.
	new := table snapshotAt: #new.
	gt := table snapshotAt: #gt.
	onAliases := aReport impacts
			select: [ :each | each row isMethod and: [ (each row stateAt: #new) aliasTarget notNil ] ].
	self
		assert: (onAliases
				noneSatisfy: [ :each | #(#replacement #inPlaceModification) includes: each ruleName ]).
	self
		assert: ((onAliases
				select: [ :each | 
					#(#selfSendOfRemoved #superSendOfRemoved #overrideOfRemoved)
						includes: each ruleName ])
				allSatisfy: [ :each | 
					| method target |
					method := gt methodAt: each relatedKey.
					target := (new aliasTargetOf: method className) ifNil: [ method className ].
					(each ruleName = #selfSendOfRemoved
						ifTrue: [ table
								definerOf: each row selector
								from: target
								isMeta: method isMeta
								after: #new ]
						ifFalse: [ table
								firstDefinerOf: each row selector
								above: target
								isMeta: method isMeta
								after: #new ]) isNil ]).
	self
		assert: ((aReport impacts collect: [ :each | each identity ]) asSet
				includes: #(#broken #selfSendOfRemoved 'MetacelloVersion>>#versionNumber' 'MetacelloVersion>>#=')).
	self
		assert: (aReport impacts
				noneSatisfy: [ :each | each key = 'ConfigurationOf class>>#project' ]).
	self
		assert: ((aReport impacts select: [ :each | each risk = #renamed ])
				allSatisfy: [ :each | 
					each isFailing
						= (#(#overwritesTargetMethod #redefinitionOfRenamedClass) includes: each ruleName) ])
]

{ #category : #'examples - images' }
GtPharoUpgradeRealRunExamples >> failingScriptReportsExitCodeAndStderr [
	"The script file is removed afterwards: the example leaves nothing in the real cache"

	<gtExample>
	<noTest>
	| image message |
	image := self newBase.
	image timeout: 30 seconds.
	message := [ [ image
			runScript: '[ :a | 1/0 ]'
			named: 'failing-example'
			arguments: {'x'}
			producing: image cacheFolder / 'failing-example-out.txt'.
		nil ] on: Error do: [ :e | e messageText ] ]
			ensure: [ (image cacheFolder / 'failing-example-script.st') ensureDelete ].
	self assert: message notNil.
	self assert: (message includesSubstring: 'exit code 1').
	self assert: (message includesSubstring: 'ZeroDivide').
	self assert: (image lastRunInfo at: #exitCode) equals: 1.
	self assert: (image cacheFolder / 'failing-example-script.st') exists not.
	^ message
]

{ #category : #'examples - images' }
GtPharoUpgradeRealRunExamples >> gtImage [
	<gtExample>
	<noTest>
	| image |
	image := GtPharoUpgradeRunningImage currentReusingCache.
	self assert: image snapshot methods size > 300000.
	self assert: image snapshot errors isEmpty.
	^ image
]

{ #category : #'examples - images' }
GtPharoUpgradeRealRunExamples >> newBase [
	<gtExample>
	<noTest>
	| image |
	image := GtPharoUpgradeBaseImage
			major: 13
			build: 754
			sha: '27069241a2'.
	self assert: image isAvailable.
	self assert: image snapshot methods size > 100000.
	^ image
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeRealRunExamples >> newBase800 [
	<gtExample>
	<noTest>
	| image |
	image := GtPharoUpgradeBaseImage
			major: 14
			build: 800
			sha: 'c7eaacf0db'.
	self assert: image isAvailable.
	self assert: image snapshot methods size > 100000.
	self
		assert: (image snapshot aliasTargetOf: #RBRefactoryChange)
		equals: #ReChange.
	self assert: (image snapshot aliasTargetOf: #Breakpoint) isNil.
	^ image
]

{ #category : #'examples - images' }
GtPharoUpgradeRealRunExamples >> oldBase [
	<gtExample>
	<noTest>
	| image |
	image := GtPharoUpgradeBaseImage
			major: 13
			build: 750
			sha: '81f614957c'.
	self assert: image isAvailable.
	self assert: image snapshot methods size > 100000.
	^ image
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeRealRunExamples >> portWorkbench750To800 [
	"Takes about 70 s: run it in a forked process"

	<gtExample>
	<noTest>
	| workbench rename phaseOfItem |
	workbench := self report750To800
			portWorkbenchTrackedIn: FileSystem memory root / 'port-workbench.ston'.
	rename := workbench workItems
			select: [ :each | each rootCause = 'rename RBRefactoryChange -> ReChange' ].
	self assert: rename size equals: 1.
	self assert: rename first phase equals: 1.
	phaseOfItem := [ :aRootCause | 
		(workbench workItems
			detect: [ :each | each rootCause = aRootCause ]
			ifNone: [ nil ]) ifNotNil: [ :anItem | anItem phase ] ].
	self assert: (phaseOfItem value: 'rename RBParser -> OCParser') > 1.
	self
		assert: ((phaseOfItem value: 'rename ConfigurationOf -> BaselineOf') ifNil: [ 3 ]) > 1.
	self
		assert: (workbench threeWayMerges anySatisfy: [ :each | each name = #WorkingSession ]).
	self
		assert: (workbench
				phaseOf: (workbench impacts
						detect: [ :each | each ruleName = #classRedefinition and: [ each key = #WorkingSession ] ]))
		equals: 1.
	self
		assert: (workbench workItems
				anySatisfy: [ :each | each rootCause = 'removal of Breakpoint' ]).
	self
		assert: ((workbench workItems select: [ :each | each phase = 5 ])
				noneSatisfy: [ :each | 
					(each impacts allSatisfy: [ :anImpact | anImpact risk = #indirect ])
						and: [ (each rootCause beginsWith: 'changed callers of the GT patch ') not ] ]).
	^ workbench
]

{ #category : #'examples - report' }
GtPharoUpgradeRealRunExamples >> report750To754 [
	<gtExample>
	<noTest>
	| report identities lgit |
	report := GtPharoUpgradeImpactReportBuilder new
			oldBase: self oldBase;
			newBase: self newBase;
			gtImage: self gtImage;
			build.
	identities := (report impacts collect: [ :each | each identity ]) asSet.
	self
		assert: (report diff changes collect: [ :each | each key ]) asSet
		equals: #('MCClassDefinition>>#hash' 'ZnConstants class>>#maximumLineLength' 'ZnNetworkingUtils>>#serverSocketOn:' 'ZnNetworkingUtils>>#serverSocketOn:interface:' 'MCStWriterTest>>#expectedClassMethodDefinition' 'MCStWriterTest>>#expectedMethodDefinition' 'MCClassDefinitionTest>>#testHashAgreesWithEquality' 'MCStWriterTest>>#testMethodDefinitionStampFractions')
				asSet.
	self
		assert: ((report impactsOfRisk: #lostChange) collect: [ :each | each identity ]) asSet
		equals: #(#(#lostChange #diverged 'ZnConstants class>>#maximumLineLength' nil) #(#lostChange #keptOld 'ZnNetworkingUtils>>#serverSocketOn:' nil) #(#lostChange #keptOld 'ZnNetworkingUtils>>#serverSocketOn:interface:' nil))
				asSet.
	self
		assert: ((report impactsOfRisk: #indirect) collect: [ :each | each identity ]) asSet
		equals: #(#(#indirect #indirect 'ZnNetworkingUtils>>#serverSocketOn:' 'Socket>>#listenOn:backlogSize:') #(#indirect #indirect 'ZnNetworkingUtils>>#serverSocketOn:interface:' 'Socket>>#listenOn:backlogSize:interface:'))
				asSet.
	self
		assert: (report impactsOfRisk: #indirect) compiledMethodsInGt asSet
		equals: {Socket >> #listenOn:backlogSize:.
				Socket >> #listenOn:backlogSize:interface:} asSet.
	self assert: (report impactsOfRisk: #conflict) isEmpty.
	self
		assert: (report impacts noneSatisfy: [ :each | each key = 'MCClassDefinition>>#hash' ]).
	self assert: (report candidatesIn: #noOp) size equals: 10.
	lgit := 'LGitExternalObject>>#withReturnHandlerDo:'.
	self
		assert: (report footprint entriesAt: lgit) first kind
		equals: #subclassOverride.
	self
		assert: (report patchStatuses detect: [ :each | each key = lgit ]) originalKey
		equals: 'TLGitCalloutTrait>>#withReturnHandlerDo:'.
	self assert: (report candidates noneSatisfy: [ :each | each key = lgit ]).
	self
		assert: ((report candidatesIn: #gtAuthored)
				anySatisfy: [ :each | each key = 'FFIEnumeration>>#hash' ]).
	self assert: report isPassed not.
	self assert: report verdict equals: 'FAIL: lostChange 3'.
	self assert: report snapshotErrors isEmpty.
	^ report
]

{ #category : #'examples - major upgrade' }
GtPharoUpgradeRealRunExamples >> report750To800 [
	"Takes about 60 s: run it in a forked process"

	<gtExample>
	<noTest>
	| report identities merge |
	report := GtPharoUpgradeImpactReportBuilder new
			oldBase: self oldBase;
			newBase: self newBase800;
			gtImage: self gtImage;
			build.
	identities := (report impacts collect: [ :each | each identity ]) asSet.
	self
		assert: (identities
				includes: #(#renamed #mergesIntoTarget #RBRefactoryChange 'RBRefactoryChange>>#gtAllChanges')).
	self
		assert: (identities includes: #(#conflict #classRedefinition #WorkingSession nil)).
	merge := GtPharoUpgradeClassMerge
			row: (report table classRowAt: #WorkingSession).
	self
		assert: (((merge changesAt: #instanceSlotNames) at: 'Pharo removes')
				includes: 'properties').
	self
		assert: (((merge changesAt: #instanceSlotNames) at: 'GT adds') includes: 'id').
	self assert: merge hasSlotConflict.
	self
		assert: (identities
				includes: #(#broken #selfSendNotUnderstood 'Context>>#shortDebugStackOn:' nil 'debugStack:on:')).
	self
		assert: (identities
				includes: #(#inheritedNow #patchOfMovedMethod 'ClassDescription>>#compileSilently:classified:notifying:' nil)).
	self
		assert: (identities
				includes: #(#shadowing #newOverride 'DebugSession>>#initialize' 'GtDebugSession>>#initialize')).
	self
		assert: (identities includes: #(#shadowing #replacedAddition 'TestCase>>#debug:' nil)).
	self
		assert: (identities
				includes: #(#lostAddition #lostAddition 'ManifestZincHTTP class>>#manuallyResolvedDependencies' nil)).
	self
		assert: (identities
				includes: #(#broken #extensionOfRemovedClass #Breakpoint 'Breakpoint>>#initialize')).
	self
		assert: ((report impactsOfRisk: #renamed)
				noneSatisfy: [ :each | each key = #Breakpoint ]).
	self assertNoFalseFindingOnAliasedClassesIn: report.
	self assertNoCompileProblemFromGtSlotsIn: report.
	self assert: report isPassed not.
	^ report
]

{ #category : #'examples - images' }
GtPharoUpgradeRealRunExamples >> sameSourceGivesSameKeyInBaseAndGtImage [
	"Run 2 fetches the source of one key from the old base and from this image: the same source gives the same key in both snapshots"

	<gtExample>
	<noTest>
	| base gt key |
	key := 'Point>>#x'.
	base := self oldBase.
	gt := GtPharoUpgradeRunningImage forClassNames: #(#Point).
	base ensureSourcesForKeys: {key}.
	gt ensureSourcesForKeys: {key}.
	self assert: (base sourceAt: key) notNil.
	self assert: (base sourceAt: key) equals: (gt sourceAt: key).
	self
		assert: (base snapshot methodAt: key) sourceKey
		equals: (gt snapshot methodAt: key) sourceKey.
	^ gt
]
