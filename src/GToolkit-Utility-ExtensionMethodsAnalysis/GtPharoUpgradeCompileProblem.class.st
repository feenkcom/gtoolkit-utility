"
I am one problem of the compile check: a GT method key, the kind (#syntaxError #compileError #undeclared #unknownSelector #selfSendNotUnderstood #superSendNotUnderstood) and the missing name or error text.
"
Class {
	#name : #GtPharoUpgradeCompileProblem,
	#superclass : #Object,
	#instVars : [
		'key',
		'kind',
		'name'
	],
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #'instance creation' }
GtPharoUpgradeCompileProblem class >> key: aKey kind: aSymbol name: aString [
	^ self new
		setKey: aKey
		kind: aSymbol
		name: aString
]

{ #category : #printing }
GtPharoUpgradeCompileProblem >> description [
	^ kind , ' ' , name
]

{ #category : #accessing }
GtPharoUpgradeCompileProblem >> identity [
	^ {key.
		kind.
		name}
]

{ #category : #accessing }
GtPharoUpgradeCompileProblem >> key [
	^ key
]

{ #category : #accessing }
GtPharoUpgradeCompileProblem >> kind [
	^ kind
]

{ #category : #accessing }
GtPharoUpgradeCompileProblem >> name [
	^ name
]

{ #category : #printing }
GtPharoUpgradeCompileProblem >> printOn: aStream [
	aStream
		nextPutAll: key;
		nextPutAll: ': ';
		nextPutAll: self description
]

{ #category : #accessing }
GtPharoUpgradeCompileProblem >> rootCause [
	"Methods that miss the same name share one cause; a self or super send not understood may name a selector other classes implement"

	kind = #unknownSelector ifTrue: [ ^ 'missing selector ' , name ].
	(#(#selfSendNotUnderstood #superSendNotUnderstood) includes: kind)
		ifTrue: [ ^ 'send of ' , name , ' not understood' ].
	kind = #undeclared ifTrue: [ ^ 'undeclared ' , name ].
	^ key
]

{ #category : #initialization }
GtPharoUpgradeCompileProblem >> setKey: aKey kind: aSymbol name: aString [
	key := aKey.
	kind := aSymbol.
	name := aString asString
]
