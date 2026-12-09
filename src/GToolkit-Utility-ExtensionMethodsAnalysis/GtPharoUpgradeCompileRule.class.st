"
Broken in the new base: the GT source of a method on a base class (or on a class the new base keeps as an alias, compiled on its target) has a problem in the compile check (run 3) of the new base that it does not have in the old base, e.g. Context>>#shortDebugStackOn: sends debugStack:on:, which Pharo 14 removed. The root cause is ""missing selector X"" when nothing implements X after the upgrade, ""send of X not understood"" for a self or super send of a selector other classes still implement, ""undeclared X"" for a name.
"
Class {
	#name : #GtPharoUpgradeCompileRule,
	#superclass : #GtPharoUpgradeRule,
	#category : #'GToolkit-Utility-ExtensionMethodsAnalysis-UpgradeImpact'
}

{ #category : #testing }
GtPharoUpgradeCompileRule >> impactsOn: aRow [
	self table compileCheck ifNil: [ ^ #() ].
	^ (self table compileCheck newProblemsAt: aRow key)
		collect: [ :each | 
			(self
				impactOn: aRow
				rule: each kind
				reason: 'In the new base (not in the old one), GT''s code has: '
						, each description)
				rootCause: (self rootCauseOf: each);
				detail: each name;
				yourself ]
]

{ #category : #accessing }
GtPharoUpgradeCompileRule >> risk [
	^ #broken
]

{ #category : #accessing }
GtPharoUpgradeCompileRule >> rootCauseOf: aProblem [
	"A self or super send of a selector nothing implements is a missing selector, like the send findings of Broken"

	((#(#selfSendNotUnderstood #superSendNotUnderstood) includes: aProblem kind)
		and: [ self table isGoneEverywhere: aProblem name asSymbol ])
		ifTrue: [ ^ 'missing selector ' , aProblem name ].
	^ aProblem rootCause
]
