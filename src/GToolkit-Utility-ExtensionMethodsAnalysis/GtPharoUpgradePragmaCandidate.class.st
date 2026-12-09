"
I am one entry of the candidate lists for the later pragma step: the action (#addPragma, #removeGtMethod, #review, #keep, #none), the list, the method, package, repository, an editable suggested argument (default #Pharo) and the base key (the old base method the GT method replaces or overrides). Test packages and Object overrides are flagged and hidden by default.
My source views (TGtPharoUpgradeWithSources) compare the base key in Pharo with the GT method.
"
Class {
	#name : #GtPharoUpgradePragmaCandidate,
	#superclass : #Object,
	#traits : 'TGtPharoUpgradeWithSources',
	#classTraits : 'TGtPharoUpgradeWithSources classTrait',
	#instVars : [
		'action',
		'list',
		'record',
		'repositoryName',
		'suggestedArgument',
		'reason',
		'baseKey',
		'keyTable'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #accessing }
GtPharoUpgradePragmaCandidate class >> lists [
	^ #(#gtAuthored #fork #subclassOverride #noOp #pragmaOnly #staleMarker #compatibility #nonVersionMarker)
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate class >> tsvColumns [
	^ #('action' 'list' 'method' 'package' 'repository' 'suggestedArgument' 'currentArgument' 'baseMethod' 'inTestPackage' 'overridesObject' 'reason')
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> action [
	^ action
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> action: aSymbol [
	action := aSymbol
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> baseKey [
	^ baseKey
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> baseKey: aKey [
	baseKey := aKey
]

{ #category : #views }
GtPharoUpgradePragmaCandidate >> gtDetailsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Details';
		priority: 10;
		question: 'What does the later pragma step need for this method?';
		items: [ self class tsvColumns with: self tsvFields collect: [ :a :b | a -> b ] ];
		column: 'Field'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ]
]

{ #category : #testing }
GtPharoUpgradePragmaCandidate >> isHiddenByDefault [
	^ self isInTestPackage or: [ self isObjectOverride ]
]

{ #category : #testing }
GtPharoUpgradePragmaCandidate >> isInTestPackage [
	^ record packageName includesSubstring: 'Test'
]

{ #category : #testing }
GtPharoUpgradePragmaCandidate >> isObjectOverride [
	"A patch of an Object method itself has its own key as base key: it is not an override"

	^ baseKey notNil
		and: [ baseKey ~= self key
				and: [ #('Object>>#' 'Object class>>#' 'ProtoObject>>#')
						anySatisfy: [ :each | baseKey beginsWith: each ] ] ]
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> key [
	^ record key
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> keyTable: aKeyTable [
	keyTable := aKeyTable
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> list [
	^ list
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> list: aSymbol [
	list := aSymbol
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> listRank [
	^ self class lists indexOf: list
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> packageName [
	^ record packageName
]

{ #category : #printing }
GtPharoUpgradePragmaCandidate >> printOn: aStream [
	aStream
		nextPutAll: action;
		space;
		print: record;
		nextPutAll: ' (';
		nextPutAll: list;
		nextPutAll: ')'
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> reason [
	^ reason
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> reason: aString [
	reason := aString
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> record [
	^ record
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> record: aRecord [
	record := aRecord
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> repositoryName [
	^ repositoryName
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> repositoryName: aString [
	repositoryName := aString
]

{ #category : #sources }
GtPharoUpgradePragmaCandidate >> sourceBaseKey [
	^ baseKey ifNil: [ record key ]
]

{ #category : #sources }
GtPharoUpgradePragmaCandidate >> sourceKey [
	^ record key
]

{ #category : #sources }
GtPharoUpgradePragmaCandidate >> sourceTable [
	^ keyTable
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> suggestedArgument [
	^ suggestedArgument
]

{ #category : #accessing }
GtPharoUpgradePragmaCandidate >> suggestedArgument: aSymbol [
	suggestedArgument := aSymbol
]

{ #category : #converting }
GtPharoUpgradePragmaCandidate >> tsvFields [
	^ {action.
		list.
		self key.
		record packageName.
		repositoryName.
		suggestedArgument ifNil: [ '' ].
		record patchArgument ifNil: [ '' ].
		baseKey ifNil: [ '' ].
		self isInTestPackage printString.
		self isObjectOverride printString.
		reason} collect: [ :each | each asString ]
]
