"
I am run 3: the GT sources of the GT-changed methods on base classes are compiled, without installing them, in the old and in the new base, with the slots and class variables GT adds declared. The classes are those both bases have, and the classes the new base keeps only as an alias: there the GT method is compiled on the alias target (compileClassNameOf:in:), and its problems are keyed back to GT's method on the old name. Names GT provides (in GT and not in the old base) are not problems; sends to self and super are looked up from the receiver class in the hierarchy with GT's code loaded. Only the problems the old base does not have are upgrade impacts; the others are shown apart. GT classes are not recreated in the bases (decision E2).
"
Class {
	#name : #GtPharoUpgradeCompileCheck,
	#superclass : #Object,
	#instVars : [
		'table',
		'problemsByRole'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeCompileCheck class >> table: aKeyTable [
	^ self new setTable: aKeyTable
]

{ #category : #request }
GtPharoUpgradeCompileCheck >> compileClassNameOf: aClassName in: aRole [
	"The class a GT method is compiled on in the base of aRole: the alias target for a renamed class"

	| snapshot |
	snapshot := table snapshotAt: aRole.
	^ (snapshot isAliasOnly: aClassName)
		ifTrue: [ snapshot aliasTargetOf: aClassName ]
		ifFalse: [ aClassName ]
]

{ #category : #request }
GtPharoUpgradeCompileCheck >> declarationOf: aClassName in: aRole [
	"The slots and class variables the GT definition of the class has and the class it is compiled on in the base of aRole lacks"

	| gtRecord compileName baseRecord |
	gtRecord := table gtSnapshot classAt: aClassName.
	compileName := self compileClassNameOf: aClassName in: aRole.
	baseRecord := (table snapshotAt: aRole) classAt: compileName.
	^ (Array with: compileName asString)
		, (#(#instanceSlotNames #classSlotNames #classVariableNames)
				collect: [ :aField | (gtRecord perform: aField) copyWithoutAll: (baseRecord perform: aField) ])
]

{ #category : #request }
GtPharoUpgradeCompileCheck >> declarationsFor: someMethods in: aRole [
	^ (((someMethods collect: [ :each | each className ]) asSet asSortedCollection
		collect: [ :aClassName | self declarationOf: aClassName in: aRole ])
		select: [ :each | each allButFirst anySatisfy: [ :someNames | someNames notEmpty ] ])
		asArray
]

{ #category : #parsing }
GtPharoUpgradeCompileCheck >> gtKeyForClassName: aClassName isMeta: aBoolean selector: aSelectorOrEmpty in: aRole [
	"A result on an alias target belongs to GT's method, or class definition, on the old class name"

	| key |
	aSelectorOrEmpty isEmpty
		ifTrue: [ ^ (self methodsToCompile
				detect: [ :each | 
					each className asSymbol ~= aClassName asSymbol
						and: [ (self compileClassNameOf: each className in: aRole) asSymbol
								= aClassName asSymbol ] ]
				ifNone: [ nil ])
				ifNil: [ aClassName asSymbol ]
				ifNotNil: [ :aMethod | aMethod className asSymbol ] ].
	key := GtPharoUpgradeMethodRecord
			keyForClassName: aClassName
			isMeta: aBoolean
			selector: aSelectorOrEmpty.
	(table gtChangedMethods includesKey: key) ifTrue: [ ^ key ].
	^ ((table gtChangedImplementorsOf: aSelectorOrEmpty)
		detect: [ :each | 
			each isMeta = aBoolean
				and: [ (self compileClassNameOf: each className in: aRole) asSymbol
						= aClassName asSymbol ] ]
		ifNone: [ nil ]) ifNil: [ key ] ifNotNil: [ :aMethod | aMethod key ]
]

{ #category : #views }
GtPharoUpgradeCompileCheck >> gtNewProblemsFor: aView [
	<gtView>
	^ self
		problemsViewIn: aView
		title: 'New problems'
		priority: 1
		question: 'Which GT sources fail in the new base but not in the old one?'
		items: [ self newProblems ]
]

{ #category : #views }
GtPharoUpgradeCompileCheck >> gtPreExistingProblemsFor: aView [
	<gtView>
	^ self
		problemsViewIn: aView
		title: 'Already in the old base'
		priority: 2
		question: 'Which GT sources fail in both bases (not an upgrade impact)?'
		items: [ self preExistingProblems ]
]

{ #category : #results }
GtPharoUpgradeCompileCheck >> kindOfStatus: aString [
	"A compile error on an undeclared name repeats the undeclared list, which already leaves out the names GT provides"

	(aString = 'ok' or: [ aString = 'noClass' ]) ifTrue: [ ^ nil ].
	aString = 'syntaxError' ifTrue: [ ^ #syntaxError ].
	(aString includesSubstring: 'ndeclared') ifTrue: [ ^ nil ].
	(aString beginsWith: 'declarationError') ifTrue: [ ^ #declarationError ].
	^ #compileError
]

{ #category : #request }
GtPharoUpgradeCompileCheck >> methodsToCompile [
	"GT-changed methods on classes the old base has and the new base has too, or keeps as an alias: those are compiled on the alias target"

	| old new |
	old := table snapshotAt: #old.
	new := table snapshotAt: #new.
	^ (table gtChangedMethods values
		select: [ :each | 
			(old classAt: each className) notNil
				and: [ (new classAt: each className) notNil or: [ new isAliasOnly: each className ] ] ])
		sorted: [ :a :b | a key <= b key ]
]

{ #category : #results }
GtPharoUpgradeCompileCheck >> newProblems [
	"Problems the new base has and the old base does not have"

	| oldIdentities |
	oldIdentities := ((self problemsAfter: #old) collect: [ :each | each identity ])
			asSet.
	^ (self problemsAfter: #new)
		reject: [ :each | oldIdentities includes: each identity ]
]

{ #category : #results }
GtPharoUpgradeCompileCheck >> newProblemsAt: aKey [
	(self problemsAfter: #new)
		detect: [ :each | each key = aKey ]
		ifNone: [ ^ #() ].
	^ self newProblems select: [ :each | each key = aKey ]
]

{ #category : #results }
GtPharoUpgradeCompileCheck >> preExistingProblems [
	| newIdentities |
	newIdentities := (self newProblems collect: [ :each | each identity ]) asSet.
	^ (self problemsAfter: #new)
		reject: [ :each | newIdentities includes: each identity ]
]

{ #category : #printing }
GtPharoUpgradeCompileCheck >> printOn: aStream [
	aStream
		nextPutAll: 'Compile check (';
		print: self newProblems size;
		nextPutAll: ' new problems, ';
		print: self preExistingProblems size;
		nextPutAll: ' already in the old base)'
]

{ #category : #results }
GtPharoUpgradeCompileCheck >> problemKeys [
	^ (self newProblems collect: [ :each | each key ]) asSet
]

{ #category : #running }
GtPharoUpgradeCompileCheck >> problems: someProblems after: aRole [
	problemsByRole at: aRole put: someProblems asArray
]

{ #category : #results }
GtPharoUpgradeCompileCheck >> problemsAfter: aRole [
	^ problemsByRole at: aRole ifAbsent: [ #() ]
]

{ #category : #results }
GtPharoUpgradeCompileCheck >> problemsIn: aResult after: aRole [
	"aResult: class name, meta flag, selector, status, undeclared names, unknown selectors, self sends and super sends the base class does not understand. A declaration error has no selector: its key is the class name. A result on an alias target is keyed by GT's method on the old name"

	| key sender problems |
	key := self
			gtKeyForClassName: (aResult at: 1)
			isMeta: (aResult at: 2) = '1'
			selector: (aResult at: 3)
			in: aRole.
	sender := table gtChangedMethods at: key ifAbsent: [ nil ].
	problems := OrderedCollection new.
	(self kindOfStatus: (aResult at: 4))
		ifNotNil: [ :aKind | 
			problems
				add: (GtPharoUpgradeCompileProblem
						key: key
						kind: aKind
						name: (aResult at: 4)) ].
	((aResult at: 5) reject: [ :each | table isGtProvidedClass: each ])
		do: [ :each | 
			problems
				add: (GtPharoUpgradeCompileProblem
						key: key
						kind: #undeclared
						name: each) ].
	((aResult at: 6)
		reject: [ :each | table isGtProvidedSelector: each after: aRole ])
		do: [ :each | 
			problems
				add: (GtPharoUpgradeCompileProblem
						key: key
						kind: #unknownSelector
						name: each) ].
	sender ifNil: [ ^ problems ].
	#(#self #super)
		with: {aResult at: 7.
				aResult at: 8}
		do: [ :aReceiverName :someSelectors | 
			(someSelectors
				reject: [ :each | 
					(table
						lookupOf: each asSymbol
						sentBy: sender
						to: aReceiverName
						after: aRole) notNil ])
				do: [ :each | 
					problems
						add: (GtPharoUpgradeCompileProblem
								key: key
								kind: (aReceiverName , 'SendNotUnderstood') asSymbol
								name: each) ] ].
	^ problems
]

{ #category : #views }
GtPharoUpgradeCompileCheck >> problemsViewIn: aView title: aTitle priority: aNumber question: aQuestion items: aBlock [
	^ aView columnedList
		title: aTitle;
		priority: aNumber;
		question: aQuestion;
		items: [ aBlock value asArray sorted: [ :a :b | a key <= b key ] ];
		column: 'GT method' text: [ :each | each key ];
		column: 'Problem'
			text: [ :each | each kind ]
			width: 180;
		column: 'Name' text: [ :each | each name ]
]

{ #category : #request }
GtPharoUpgradeCompileCheck >> requestFor: aRole [
	| methods |
	methods := self methodsToCompile.
	^ Dictionary new
		at: 'declarations' put: (self declarationsFor: methods in: aRole);
		at: 'methods'
			put: (methods
					collect: [ :each | 
						{(self compileClassNameOf: each className in: aRole) asString.
							each isMeta ifTrue: [ '1' ] ifFalse: [ '0' ].
							each selector asString.
							(table codeQuery sourceAt: each key) ifNil: [ '' ]} ]) asArray;
		yourself
]

{ #category : #running }
GtPharoUpgradeCompileCheck >> runIn: anImage as: aRole [
	"aRole is #old or #new: the base anImage is"

	| results |
	results := anImage compileResultsFor: (self requestFor: aRole).
	self
		problems: (results flatCollect: [ :each | self problemsIn: each after: aRole ])
		after: aRole
]

{ #category : #initialization }
GtPharoUpgradeCompileCheck >> setTable: aKeyTable [
	table := aKeyTable.
	problemsByRole := Dictionary new
]
