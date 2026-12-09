"
I apply the impact rules to the rows the key table asks to test (rows with a Pharo change, and rows whose GT code has a new problem in the compile check). The Upgrade check and the Port workbench read the same impacts. The images are the key table's. Indirect is the only limited rule: maximumIndirectImplementors is a setting, each selector it skips is recorded and the report's Limits view shows the limit and the skipped selectors, so no cap is silent.
"
Class {
	#name : #GtPharoUpgradeImpactAnalyzer,
	#superclass : #Object,
	#instVars : [
		'table',
		'rules',
		'impacts',
		'maximumIndirectImplementors',
		'ignoredSelectors',
		'skippedByLimit'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradeImpactAnalyzer class >> defaultIgnoredSelectors [
	^ #(#hash #= #'==' #'~=' #printOn: #printString #displayString #initialize #new #new: #value #value: #size #at: #at:put: #at:ifAbsent: #do: #name #, #yourself #isEmpty #notEmpty #includes: #add: #class #ifTrue: #ifFalse: #ifTrue:ifFalse: #isNil #notNil #ifNil: #ifNotNil: #ifNil:ifNotNil: #collect: #select: #reject: #detect:ifNone: #error: #signal #signal: #close #contents #nextPutAll: #nextPut: #next #atEnd #copy #postCopy #asString #asSymbol #key #parent #and: #or: #not #+ #- #* #/ #< #> #'<=' #'>=' #max: #min: #to:do: #whileTrue: #whileFalse: #timesRepeat: #on:do: #ensure: #first #last #isString #isSymbol #respondsTo: #perform: #crLog #traceCr: #assert: #deny: #assert:equals:)
]

{ #category : #'instance creation' }
GtPharoUpgradeImpactAnalyzer class >> table: aKeyTable [
	^ self new setTable: aKeyTable
]

{ #category : #rules }
GtPharoUpgradeImpactAnalyzer >> addRule: aRuleClass [
	rules := self rules copyWith: (aRuleClass analyzer: self)
]

{ #category : #computing }
GtPharoUpgradeImpactAnalyzer >> applyRules [
	impacts := OrderedCollection withAll: (self impactsOnRows: table rowsToTest).
	^ impacts
]

{ #category : #rules }
GtPharoUpgradeImpactAnalyzer >> defaultRuleClasses [
	^ {GtPharoUpgradeConflictRule.
		GtPharoUpgradeLostChangeRule.
		GtPharoUpgradeLostAdditionRule.
		GtPharoUpgradeBrokenRule.
		GtPharoUpgradeCompileRule.
		GtPharoUpgradeRenamedRule.
		GtPharoUpgradeInheritedNowRule.
		GtPharoUpgradeShadowingRule.
		GtPharoUpgradeDriftRule.
		GtPharoUpgradeDeprecatedRule.
		GtPharoUpgradeIndirectRule.
		GtPharoUpgradeBackportRule}
]

{ #category : #sources }
GtPharoUpgradeImpactAnalyzer >> ensureSourcesOfChangedMethods [
	| changed |
	changed := table changedRows select: [ :each | each isMethod ].
	#(#old #new)
		do: [ :aRole | 
			(self imageAt: aRole)
				ensureSourcesForKeys: ((changed select: [ :each | each isPresentIn: aRole ])
						collect: [ :each | each key ]) ]
]

{ #category : #sources }
GtPharoUpgradeImpactAnalyzer >> ensureSourcesOfImpacts [
	| keys |
	keys := (impacts flatCollect: [ :each | each sourceKeys ]) asSet
			select: [ :each | GtPharoUpgradeMethodRecord isMethodKey: each ].
	self images
		keysAndValuesDo: [ :aRole :anImage | 
			anImage
				ensureSourcesForKeys: (keys select: [ :each | ((table snapshotAt: aRole) methodAt: each) notNil ]) ]
]

{ #category : #settings }
GtPharoUpgradeImpactAnalyzer >> ignoredSelectors [
	^ ignoredSelectors
		ifNil: [ ignoredSelectors := self class defaultIgnoredSelectors asSet ]
]

{ #category : #settings }
GtPharoUpgradeImpactAnalyzer >> ignoredSelectors: aCollection [
	ignoredSelectors := aCollection asSet
]

{ #category : #accessing }
GtPharoUpgradeImpactAnalyzer >> imageAt: aRole [
	^ table imageAt: aRole
]

{ #category : #accessing }
GtPharoUpgradeImpactAnalyzer >> images [
	^ table images
]

{ #category : #accessing }
GtPharoUpgradeImpactAnalyzer >> impacts [
	^ impacts
]

{ #category : #analyzing }
GtPharoUpgradeImpactAnalyzer >> impactsOnRows: someRows [
	^ someRows
		flatCollect: [ :aRow | self rules flatCollect: [ :aRule | aRule impactsOn: aRow ] ]
]

{ #category : #accessing }
GtPharoUpgradeImpactAnalyzer >> isIgnoredForIndirect: aSelector [
	(self ignoredSelectors includes: aSelector) ifTrue: [ ^ true ].
	((table snapshotAt: #new) implementorsOf: aSelector) size
		> self maximumIndirectImplementors ifFalse: [ ^ false ].
	self skip: aSelector byLimit: #maximumIndirectImplementors.
	^ true
]

{ #category : #limits }
GtPharoUpgradeImpactAnalyzer >> limitDescriptions [
	^ self limits
		collect: [ :each | 
			| skipped |
			skipped := (self skippedByLimit at: each key ifAbsent: [ #() ])
					asSortedCollection asArray.
			('Limit ' , each key , ' = ' , each value printString)
				-> (skipped size printString , ' selectors skipped'
						, (skipped
								ifEmpty: [ '' ]
								ifNotEmpty: [ ': ' , (' ' join: (skipped first: (skipped size min: 10))) ])) ]
]

{ #category : #limits }
GtPharoUpgradeImpactAnalyzer >> limits [
	^ {#maximumIndirectImplementors -> self maximumIndirectImplementors}
]

{ #category : #settings }
GtPharoUpgradeImpactAnalyzer >> maximumIndirectImplementors [
	"Indirect: a sent selector counts only when it has at most this many implementors in the new base"

	^ maximumIndirectImplementors ifNil: [ 10 ]
]

{ #category : #settings }
GtPharoUpgradeImpactAnalyzer >> maximumIndirectImplementors: anInteger [
	maximumIndirectImplementors := anInteger
]

{ #category : #rules }
GtPharoUpgradeImpactAnalyzer >> rules [
	^ rules
		ifNil: [ rules := self defaultRuleClasses collect: [ :each | each analyzer: self ] ]
]

{ #category : #initialization }
GtPharoUpgradeImpactAnalyzer >> setTable: aKeyTable [
	table := aKeyTable
]

{ #category : #limits }
GtPharoUpgradeImpactAnalyzer >> skip: aSelector byLimit: aLimitName [
	(self skippedByLimit at: aLimitName ifAbsentPut: [ Set new ]) add: aSelector
]

{ #category : #limits }
GtPharoUpgradeImpactAnalyzer >> skippedByLimit [
	^ skippedByLimit ifNil: [ skippedByLimit := Dictionary new ]
]

{ #category : #accessing }
GtPharoUpgradeImpactAnalyzer >> table [
	^ table
]
