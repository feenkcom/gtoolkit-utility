"
Renamed: Pharo removed a class but keeps its name as an alias global of another class (e.g. RBRefactoryChange -> ReChange). GT code on the old name lands on the new class: GT's extensions merge into it (#mergesIntoTarget) or overwrite one of its methods (#overwritesTargetMethod, which keeps the overwritten key for the views); GT subclasses along the whole chain (#subclassOfRenamedClass) and references (#referenceToRenamedClass) now use the new class; a GT redefinition of the old name may redefine the new class (#redefinitionOfRenamedClass).
Only #overwritesTargetMethod and #redefinitionOfRenamedClass fail the check: there GT silently changes Pharo's code. The others stay visible, because later Pharo versions remove the aliases (GtPharoUpgradeImpact class>>#failingRenamedRuleNames).
"
Class {
	#name : #GtPharoUpgradeRenamedRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #impacts }
GtPharoUpgradeRenamedRule >> extensionImpactsOn: aRow target: aClassName [
	^ ((self table gtChangedMethodsOfClass: aRow key)
		collect: [ :each | 
			| targetKey |
			targetKey := GtPharoUpgradeMethodRecord
					keyForClassName: aClassName
					isMeta: each isMeta
					selector: each selector.
			((self table snapshotAt: #new) methodAt: targetKey)
				ifNil: [ self
						impactOn: aRow
						rule: #mergesIntoTarget
						related: each key
						reason: 'GT''s method lands on ' , aClassName , ', the class the alias '
								, aRow key , ' now names, as a new method' ]
				ifNotNil: [ (self
						impactOn: aRow
						rule: #overwritesTargetMethod
						related: each key
						reason: 'GT''s method lands on ' , aClassName
								, ' and overwrites Pharo''s ' , targetKey)
						overwrittenKey: targetKey;
						yourself ] ]) asArray
]

{ #category : #testing }
GtPharoUpgradeRenamedRule >> impactsOn: aRow [
	| target impacts |
	(aRow isClass and: [ aRow hasRealChangeOfKind: #removed ]) ifFalse: [ ^ #() ].
	target := (aRow stateAt: #new) aliasTarget.
	target ifNil: [ ^ #() ].
	impacts := (self extensionImpactsOn: aRow target: target)
			, (self subclassImpactsOn: aRow target: target)
			, (self referenceImpactsOn: aRow target: target)
			, (self redefinitionImpactsOn: aRow target: target).
	impacts do: [ :each | each rootCause: 'rename ' , aRow key , ' -> ' , target ].
	^ impacts
]

{ #category : #impacts }
GtPharoUpgradeRenamedRule >> redefinitionImpactsOn: aRow target: aClassName [
	^ (aRow entryOfKind: #classRedefinition)
		ifNil: [ #() ]
		ifNotNil: [ :anEntry | 
			{self
					impactOn: aRow
					rule: #redefinitionOfRenamedClass
					reason: 'GT redefines ' , aRow key , ' (' , anEntry packageName
							, '): loading it creates a class beside ' , aClassName
							, ' or redefines it'} ]
]

{ #category : #impacts }
GtPharoUpgradeRenamedRule >> referenceImpactsOn: aRow target: aClassName [
	^ self
		impactsOn: aRow
		rule: #referenceToRenamedClass
		relatedTo: (self table gtReferencesTo: aRow key)
		reason: 'GT code references ' , aRow key , ': the alias resolves to '
				, aClassName
]

{ #category : #accessing }
GtPharoUpgradeRenamedRule >> risk [
	^ #renamed
]

{ #category : #impacts }
GtPharoUpgradeRenamedRule >> subclassImpactsOn: aRow target: aClassName [
	^ self
		impactsOn: aRow
		rule: #subclassOfRenamedClass
		relatedTo: ((self table gtClassesDefinedOver: aRow key)
				collect: [ :each | each name ])
		reason: 'A GT class inherits from ' , aRow key , ', which is now '
				, aClassName
]
