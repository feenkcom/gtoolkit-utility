"
I give an object of the upgrade analysis the source views of its key: Old vs new Pharo, Old Pharo vs GT, New Pharo vs GT, Code in GT and Local versions in GT. A diff whose sides are equal, or both absent, is hidden.
Users answer sourceTable (the key table, which reaches the three images) and sourceKey (the GT side of the diffs). sourceBaseKey is the Pharo method the GT code stands for (the overridden method of an override, the original of a gtPharoPatch: method); it defaults to sourceKey.
Code in GT and Local versions in GT show compiledMethodInGt, the method at sourceKey in the running image. An impact answers the GT code at stake instead (its gtKey), which for an indirect impact or the override of a removed method is not its key.
"
Trait {
	#name : #TGtPharoUpgradeWithSources,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #sources }
TGtPharoUpgradeWithSources >> compiledMethodInGt [
	^ self sourceTable
		ifNotNil: [ :aTable | aTable compiledMethodInGtAt: self sourceKey ]
]

{ #category : #views }
TGtPharoUpgradeWithSources >> gtCodeInGtFor: aView [
	<gtView>
	| method |
	method := self compiledMethodInGt.
	method ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Code in GT';
		priority: 5;
		question: 'What is the code of this method in the running GT image?';
		object: [ method ];
		view: #gtSourceCodeFor:
]

{ #category : #views }
TGtPharoUpgradeWithSources >> gtLocalVersionsInGtFor: aView [
	<gtView>
	| method |
	method := self compiledMethodInGt.
	method ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Local versions in GT';
		priority: 6;
		question: 'How did this method change in the running GT image? The oldest version is often the Pharo one';
		object: [ method ];
		view: #gtLocalVersionsFor:
]

{ #category : #views }
TGtPharoUpgradeWithSources >> gtNewPharoVersusGtFor: aView [
	<gtView>
	^ self
		sourceDiffViewIn: aView
		from: #new
		to: #gt
		title: 'New Pharo vs GT'
		priority: 4
		question: 'How does GT differ from the new Pharo?'
]

{ #category : #views }
TGtPharoUpgradeWithSources >> gtOldPharoVersusGtFor: aView [
	<gtView>
	^ self
		sourceDiffViewIn: aView
		from: #old
		to: #gt
		title: 'Old Pharo vs GT'
		priority: 3
		question: 'How does GT differ from the old Pharo?'
]

{ #category : #views }
TGtPharoUpgradeWithSources >> gtOldVersusNewPharoFor: aView [
	<gtView>
	^ self
		sourceDiffViewIn: aView
		from: #old
		to: #new
		title: 'Old vs new Pharo'
		priority: 2
		question: 'What did Pharo change here?'
]

{ #category : #grouping }
TGtPharoUpgradeWithSources >> keyClassName [
	"The class of the key, instance side; a package has no source table and no class"

	self sourceTable ifNil: [ ^ nil ].
	^ (GtPharoUpgradeMethodRecord isMethodKey: self sourceKey)
		ifTrue: [ GtPharoUpgradeMethodRecord classNameOfKey: self sourceKey ]
		ifFalse: [ self sourceKey asSymbol ]
]

{ #category : #sources }
TGtPharoUpgradeWithSources >> sourceBaseKey [
	^ self sourceKey
]

{ #category : #sources }
TGtPharoUpgradeWithSources >> sourceDiffFrom: aRole to: anotherRole [
	"The Pharo sides show the base key, the GT side the GT key"

	| keyOf |
	self sourceTable ifNil: [ ^ nil ].
	keyOf := [ :each | each = #gt ifTrue: [ self sourceKey ] ifFalse: [ self sourceBaseKey ] ].
	^ self sourceTable
		sourceDiffFrom: aRole
		key: (keyOf value: aRole)
		to: anotherRole
		key: (keyOf value: anotherRole)
]

{ #category : #sources }
TGtPharoUpgradeWithSources >> sourceDiffViewIn: aView from: aRole to: anotherRole title: aTitle priority: aNumber question: aQuestion [
	^ (self sourceDiffFrom: aRole to: anotherRole)
		ifNil: [ aView empty ]
		ifNotNil: [ :aDiff | 
			aDiff
				viewIn: aView
				title: aTitle
				priority: aNumber
				question: aQuestion ]
]

{ #category : #sources }
TGtPharoUpgradeWithSources >> sourceKey [
	^ self explicitRequirement
]

{ #category : #sources }
TGtPharoUpgradeWithSources >> sourceTable [
	^ self explicitRequirement
]
