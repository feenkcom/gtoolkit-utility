"
I show that the session manager forgets the classes that are removed and follows the classes that are renamed (GtSessionManager class>>#subscribeToClassChanges).
"
Class {
	#name : #GtSessionManagerExamples,
	#superclass : #Object,
	#category : #'GToolkit-Utility-SessionManager-Examples'
}

{ #category : #private }
GtSessionManagerExamples >> handlersNamed: aClassName [
	^ SessionManager default startupList select: [ :each | each handledId = aClassName ]
]

{ #category : #examples }
GtSessionManagerExamples >> removedClassIsUnregistered [
	"A class registered with the session manager is unregistered when it is removed, so that the next shutdown does not look for it"

	<gtExample>
	<return: #GtSessionManagerExamples>
	self
		withRegisteredClassNamed: #GtSessionManagerExamplesRemovedClass
		do: [ :aClass | 
			aClass removeFromSystem.
			self assert: (self handlersNamed: #GtSessionManagerExamplesRemovedClass) isEmpty ].
	^ self
]

{ #category : #examples }
GtSessionManagerExamples >> renamedClassStaysRegistered [
	"A class registered with the session manager stays registered under its new name when it is renamed"

	<gtExample>
	<return: #GtSessionManagerExamples>
	self
		withRegisteredClassNamed: #GtSessionManagerExamplesRenamedClass
		do: [ :aClass | 
			[ aClass rename: #GtSessionManagerExamplesRenamedClassTo.
			self assert: (self handlersNamed: #GtSessionManagerExamplesRenamedClass) isEmpty.
			self assert: (self handlersNamed: #GtSessionManagerExamplesRenamedClassTo) size equals: 1 ]
				ensure: [ SessionManager default unregisterClassNamed: #GtSessionManagerExamplesRenamedClassTo.
					(self class environment classNamed: #GtSessionManagerExamplesRenamedClassTo)
						ifNotNil: [ :aRenamedClass | aRenamedClass removeFromSystem ] ] ].
	^ self
]

{ #category : #private }
GtSessionManagerExamples >> withRegisteredClassNamed: aClassName do: aBlock [
	"Evaluate aBlock with a new class registered with the session manager, then remove what is left of it"

	GtSessionManager subscribeToClassChanges.
	[ | aClass |
	aClass := (Object << aClassName)
			tag: 'Examples';
			package: 'GToolkit-Utility-SessionManager-ExampleClasses';
			install.
	SessionManager default registerSystemClassNamed: aClassName.
	self assert: (self handlersNamed: aClassName) size equals: 1.
	aBlock value: aClass ]
		ensure: [ SessionManager default unregisterClassNamed: aClassName.
			(self class environment classNamed: aClassName) ifNotNil: [ :aClass | aClass removeFromSystem ].
			(self packageOrganizer packageNamed: 'GToolkit-Utility-SessionManager-ExampleClasses' ifAbsent: [ nil ])
				ifNotNil: [ :aPackage | aPackage removeFromSystem ] ]
]
