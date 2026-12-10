"
I am an index over the GT-changed code, built once: senders of each selector, references to each global, and the methods that send to super. Super senders of a selector are confirmed on the AST, on demand.
The running image builds me from compiled methods (forCompiledMethods:); the examples build me from sources (forSources:).
"
Class {
	#name : #GtPharoUpgradeCodeQuery,
	#superclass : #Object,
	#instVars : [
		'senders',
		'references',
		'sources',
		'superCandidates',
		'receiverSenders'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeCodeQuery class >> forCompiledMethods: aDictionary [
	"aDictionary maps method keys to compiled methods"

	| query |
	query := self new.
	aDictionary
		keysAndValuesDo: [ :aKey :aMethod | 
			query
				add: aKey
				sends: aMethod messages
				references: (self globalNamesReferencedBy: aMethod)
				source: [ aMethod sourceCode ]
				sendsToSuper: aMethod sendsToSuper ].
	^ query
]

{ #category : #'instance creation' }
GtPharoUpgradeCodeQuery class >> forSources: aDictionary [
	"aDictionary maps method keys to sources"

	| query |
	query := self new.
	aDictionary
		keysAndValuesDo: [ :aKey :aSource | 
			| ast |
			ast := RBParser parseMethod: aSource.
			query
				add: aKey
				sends: ast sentMessages
				references: (ast allVariables
						select: [ :each | each name first isUppercase ]
						thenCollect: [ :each | each name asSymbol ])
				source: [ aSource ]
				sendsToSuper: (self selectorsIn: aSource sentTo: #super) notEmpty ].
	^ query
]

{ #category : #parsing }
GtPharoUpgradeCodeQuery class >> globalNamesReferencedBy: aCompiledMethod [
	"The literals of nested blocks live in their CompiledBlocks, not in the literal frame of the method"

	^ ((OrderedCollection with: aCompiledMethod)
		addAll: aCompiledMethod allBlocks;
		yourself)
		flatCollect: [ :each | 
			each literals
				select: [ :aLiteral | aLiteral isVariableBinding and: [ aLiteral key isSymbol ] ]
				thenCollect: [ :aLiteral | aLiteral key ] ]
]

{ #category : #parsing }
GtPharoUpgradeCodeQuery class >> selectorsIn: aSource sentTo: aReceiverName [
	"Parsed without semantic analysis, where isSuperSend is always false: the receiver is recognised by its name"

	^ [ ((RBParser parseMethod: aSource) allChildren
		select: [ :each | 
			each isMessage
				and: [ each receiver isVariable and: [ each receiver name = aReceiverName ] ] ]
		thenCollect: [ :each | each selector ]) asSet ] on: Error do: [ Set new ]
]

{ #category : #parsing }
GtPharoUpgradeCodeQuery class >> source: aSource usesVariable: aName [
	^ [ | ast |
	ast := RBParser parseMethod: aSource.
	(ast allChildren
		anySatisfy: [ :each | each isVariable and: [ each name = aName ] ])
		and: [ (ast allDefinedVariables includes: aName) not ] ]
		on: Error
		do: [ false ]
]

{ #category : #adding }
GtPharoUpgradeCodeQuery >> add: aKey sends: someSelectors references: someNames source: aSourceBlock sendsToSuper: aBoolean [
	someSelectors
		do: [ :each | (senders at: each ifAbsentPut: [ Set new ]) add: aKey ].
	someNames
		do: [ :each | (references at: each ifAbsentPut: [ Set new ]) add: aKey ].
	sources at: aKey put: aSourceBlock.
	aBoolean ifTrue: [ superCandidates add: aKey ]
]

{ #category : #querying }
GtPharoUpgradeCodeQuery >> does: aKey send: aSelector to: aReceiverName [
	^ (self sourceAt: aKey)
		ifNil: [ false ]
		ifNotNil: [ :aSource | 
			(self class selectorsIn: aSource sentTo: aReceiverName)
				includes: aSelector asSymbol ]
]

{ #category : #views }
GtPharoUpgradeCodeQuery >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 1;
		question: 'What does the index over the GT-changed code hold?';
		items: [ {'Methods' -> sources size.
				'Selectors sent' -> senders size.
				'Globals referenced' -> references size.
				'Methods sending to super' -> superCandidates size.
				'Confirmed self or super senders (computed on demand)'
					-> receiverSenders size} ];
		column: 'Item' text: [ :each | each key ];
		column: 'Count'
			text: [ :each | each value ]
			width: 80
]

{ #category : #initialization }
GtPharoUpgradeCodeQuery >> initialize [
	super initialize.
	senders := Dictionary new.
	references := Dictionary new.
	sources := Dictionary new.
	superCandidates := Set new.
	receiverSenders := Dictionary new
]

{ #category : #querying }
GtPharoUpgradeCodeQuery >> keysAmong: someKeys usingVariable: aName [
	^ someKeys
		select: [ :aKey | 
			(self sourceAt: aKey)
				ifNil: [ false ]
				ifNotNil: [ :aSource | self class source: aSource usesVariable: aName ] ]
]

{ #category : #printing }
GtPharoUpgradeCodeQuery >> printOn: aStream [
	aStream
		nextPutAll: 'Code query (';
		print: senders size;
		nextPutAll: ' selectors sent, ';
		print: references size;
		nextPutAll: ' globals referenced, ';
		print: superCandidates size;
		nextPutAll: ' methods sending to super)'
]

{ #category : #querying }
GtPharoUpgradeCodeQuery >> referencedNames [
	^ references keys
]

{ #category : #querying }
GtPharoUpgradeCodeQuery >> referencesTo: aGlobalName [
	^ references at: aGlobalName asSymbol ifAbsent: [ #() ]
]

{ #category : #querying }
GtPharoUpgradeCodeQuery >> sendersOf: aSelector [
	^ senders at: aSelector asSymbol ifAbsent: [ #() ]
]

{ #category : #querying }
GtPharoUpgradeCodeQuery >> sourceAt: aKey [
	^ (sources at: aKey ifAbsent: [ [ nil ] ]) value
]

{ #category : #querying }
GtPharoUpgradeCodeQuery >> superSendersOf: aSelector [
	^ receiverSenders
		at: aSelector asSymbol
		ifAbsentPut: [ (self sendersOf: aSelector)
				select: [ :aKey | 
					(superCandidates includes: aKey)
						and: [ self
								does: aKey
								send: aSelector
								to: #super ] ] ]
]
