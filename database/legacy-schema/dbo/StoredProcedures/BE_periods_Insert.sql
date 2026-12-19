






CREATE PROCEDURE [dbo].[BE_periods_Insert]
@campaignId bigInt,
@periodName nvarchar(255),
@periodNameEn varchar(255),
@fromdate date,
@toDate date,
@ispublished bit,
@publishNotes nvarchar(255),
@isActive bit,
@remarks nvarchar(255)
AS
	SET NOCOUNT ON;


	if (SELECT COUNT(P.periodId) from periods as P 
	WHERE P.campaignId = @campaignId
	and( @fromdate Between P.fromDate and P.toDate
	OR  @toDate Between P.fromDate and P.toDate
	))
	 > 0
	 THROW 70000,'THROW Periods OverlapError ',1
	 ELSE
Insert into periods 
([periodName]
      ,[periodNameEN]
      ,[campaignId]
      ,[fromDate]
      ,[toDate]
      ,[isPublished]
      ,[publishNotes]
      ,[isActive]
      ,[remarks])
	  Values 
	  (
	  @periodName 
	  , @periodNameEn
	  , @campaignId
	  , @fromdate
	  , @toDate
	  ,@ispublished
	  , @publishNotes 
	  ,@isActive
	  , @remarks
	  ) 
	  SELECT * from periods where periods.periodId = SCOPE_IDENTITY()

GO

