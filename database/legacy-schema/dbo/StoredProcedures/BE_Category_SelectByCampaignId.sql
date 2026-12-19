






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Category_SelectByCampaignId]

@campaignId bigint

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
	WHERE c.campaignId = @campaignId

END

GO

