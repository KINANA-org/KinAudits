






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Category_SelectByCampaignUser]

@campaignId bigint,
@userId bigInt

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT Distinct Cat.* ,classifications.*, industries.*, segments.*  FROM  categories as Cat
	Inner JOIN products as P
	ON P.categoryId = Cat.categoryId
	Inner JOIN campaignsProducts as CP
	On CP.productId = P.productId
	Inner JOIN campaigns as C
	On C.campaignId = CP.campaignId 
					

 Inner JOIN classifications on classifications.classificationId = Cat.classificationId
						  INNER JOIN
                         segments ON classifications.segmentId = segments.segmentId
 INNER JOIN
                         industries ON segments.industryId = industries.industryId
inner join deals  as D on D.dealId = C.dealId
left JOin customers as Cust On Cust.customerId = D.customerId
left JOIN customerUsers as CU On CU.customerId = Cust.customerId
WHERE (C.campaignId = @CampaignId OR @CampaignId  is Null)
and (CU.customerUserId = @userId OR @userId is Null)

END

GO

